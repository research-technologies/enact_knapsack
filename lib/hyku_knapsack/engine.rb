# frozen_string_literal: true

module HykuKnapsack
  class Engine < ::Rails::Engine
    isolate_namespace HykuKnapsack

    # Load knapsack initializers from config/initializers/ AFTER the host app's
    # initializers run (e.g. after hyku's 1flexible.rb), so knapsack overrides win.
    initializer 'hyku_knapsack.load_initializers', after: :load_config_initializers do
      Dir[HykuKnapsack::Engine.root.join('config', 'initializers', '*.rb')].sort.each do |initializer|
        load initializer
      end
    end

    def self.load_translations!
      HykuKnapsack::Engine.root.glob("config/locales/**/*.yml").each do |path|
        I18n.load_path << path.to_s
      end

      # Let's have unique load_paths.  Later entries in the I18n.load_path array take precendence
      # over earlier entries (e.g. lower array index means lower precedence).  So we need to reverse
      # the array, then call uniq (which will drop duplicates that show up later in the array).
      # Then reverse again.  (You know, kind of like an Uno reverse battle.)
      I18n.load_path = I18n.load_path.reverse.uniq.reverse
      I18n.backend.reload!
    end

    # Serve the knapsack's public/ dir; Rails only serves hyrax-webapp/public. Outside the
    # Content-Security-Policy, as hyrax-webapp/public is, because the IIIF viewer pages in it have
    # inline scripts that can't carry a nonce.
    initializer 'hyku_knapsack.static_assets' do |app|
      app.middleware.insert_before ::ActionDispatch::ContentSecurityPolicy::Middleware,
                                   ::ActionDispatch::Static, HykuKnapsack::Engine.root.join('public').to_s
    end

    # Flipflop only loads the host app's config/features.rb; register the knapsack's too.
    initializer 'hyku_knapsack.flipflop_features' do
      Flipflop::FeatureLoader.current.append(HykuKnapsack::Engine.instance)
    end

    initializer :append_migrations do |app|
      # only add the migrations if they are not already copied
      # via the rake task. Allows gem to work both with the install:migrations
      # and without it.
      if app.root.to_s != HykuKnapsack::Engine.root.to_s &&
         app.root.join('db/migrate').children.none? { |path| path.fnmatch?("*.hyku_knapsack.rb") }
        config.paths["db/migrate"].expanded.each do |expanded_path|
          app.config.paths["db/migrate"] << expanded_path
        end
      end
    end

    # Tenants created at runtime (Hyku's account UI) load schema.rb and then record
    # which migrations it covers, using ActiveRecord::Migrator.migrations_paths.
    # Rails only sets that from the app's full db/migrate list inside rake tasks, so
    # at runtime the knapsack's and engines' migration folders are missed, and the
    # next db:migrate tries to re-create their tables.
    config.after_initialize do
      ActiveRecord::Migrator.migrations_paths = Rails.application.paths["db/migrate"].to_a
    end

    config.before_initialize do
      # When running in flexible metadata mode, disable include_metadata for all resource
      # types so that schemas are driven entirely by the M3 profile rather than core_metadata.
      if ActiveModel::Type::Boolean.new.cast(ENV.fetch('HYRAX_FLEXIBLE', 'false'))
        if defined?(Hyrax) && Hyrax.respond_to?(:config)
          Hyrax.config.work_include_metadata = false
          Hyrax.config.collection_include_metadata = false
          Hyrax.config.file_set_include_metadata = false
          Hyrax.config.admin_set_include_metadata = false
        end
      end

      config.i18n.load_path += Dir["#{config.root}/config/locales/**/*.yml"]

      # if Hyku::Application.respond_to?(:user_devise_parameters=)
      #  Hyku::Application.user_devise_parameters = %i[
      #    database_authenticatable
      #    invitable
      #    recoverable
      #    rememberable
      #    trackable
      #    validatable
      #    omniauthable
      #  ]
      # end

      # Add knapsack schema search path
      if Hyrax.config.respond_to?(:schema_loader_config_search_paths)
        Hyrax.config.schema_loader_config_search_paths += [HykuKnapsack::Engine.root]
      else
        # Ensure we are prepending the Hyku::SimpleSchemaLoaderDecorator early
        require HykuKnapsack::Engine.root.join('app', 'services', 'hyrax', 'simple_schema_loader_decorator')
        Hyrax::SimpleSchemaLoader.prepend(Hyrax::SimpleSchemaLoaderDecorator)
      end
    end

    # Re-prepend the knapsack view paths so its `app/views` overrides win over the
    # webapp/Hyrax copies. See #prepend_knapsack_view_paths! for why this must re-run
    # on every reload (it is invoked from both `to_prepare` and `after_initialize`).
    def self.prepend_knapsack_view_paths!
      # This is the opposite of what you usually want to do.  Normally app views override engine
      # views but in our case things in the Knapsack override what is in the application.
      # Furthermore we need to account for when the ApplicationController and it's descendants set
      # their individual view_paths.  By looping through all descendants, we ensure that we have
      # the Knapsack views at the beginning of the list of view_paths.
      #
      # In the load sequence, when we load ApplicationController, we establish the view_path for all
      # future descendants.  When we then encounter a descendant, we copy the
      # ApplicationController's view_path to the descendant; then later after we've encountered most
      # all of the descendants we updated the ApplicationController's view_path, but that does not
      # propogate to the descendants' copied view_path.
      ([::ApplicationController] + ::ApplicationController.descendants).each do |klass|
        paths = klass.view_paths.collect(&:to_s)
        paths = [HykuKnapsack::Engine.root.join('app', 'views').to_s] + paths
        klass.view_paths = paths.uniq
      end
      ::ApplicationController.send :helper, HykuKnapsack::Engine.helpers
    end

    config.to_prepare do
      HykuKnapsack::Engine.root.glob("app/**/*_decorator*.rb").sort.each do |c|
        Rails.configuration.cache_classes ? require(c) : load(c)
      end

      HykuKnapsack::Engine.root.glob("lib/**/*_decorator*.rb").sort.each do |c|
        Rails.configuration.cache_classes ? require(c) : load(c)
      end

      # Reload pass only: to_prepare runs before concern registration, so the
      # boot pass is the inline call in config/initializers/hyrax.rb.
      # See HykuKnapsack::ReseedValidChildConcerns.
      HykuKnapsack::ReseedValidChildConcerns.call

      # Re-pin the knapsack view paths and locale precedence on every reload. Rails'
      # dev reloader resets controller view_paths and reloads the i18n backend, which
      # undoes the boot-time pinning done in `after_initialize` (that hook runs only
      # once). `to_prepare` re-runs on each reload, so without this the knapsack's view
      # and locale overrides silently revert to the webapp/Hyrax defaults until the
      # next full boot. Skip the view-path loop when ApplicationController isn't loaded
      # yet (early boot `to_prepare`); `after_initialize` handles the boot pass.
      HykuKnapsack::Engine.prepend_knapsack_view_paths! if defined?(::ApplicationController)
      HykuKnapsack::Engine.load_translations!
    end

    config.after_initialize do
      Hyrax::DerivativeService.services = [
        IiifPrint::PluggableDerivativeService
      ]

      HykuKnapsack::Engine.prepend_knapsack_view_paths!

      ##
      # Ensure that all knapsack locales are the "first choice" of keys.  We've already done this in
      # the catalog controller to appease the Blacklight constraint of having translations loaded.
      # However, between loading those translations in the catalog controller and now, the
      # underlying application and even other engines might have further amended the load path.
      # This is our "best" chance to do it at the latest possible moment.
      HykuKnapsack::Engine.load_translations!
    end
  end
end
