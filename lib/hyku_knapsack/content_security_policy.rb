# frozen_string_literal: true

require 'digest'

module HykuKnapsack
  # The parts of the Content-Security-Policy that depend on the request. The policy itself is in
  # config/initializers/content_security_policy.rb.
  #
  # Inline scripts are allowed in one of two ways:
  #
  # * a nonce, added to each literal `<script>` as its template compiles (see TemplateNonce). Most
  #   of them are in gems, so this saves overriding about 40 views. Rendered data never gets one,
  #   so an injected script stays blocked.
  # * a hash, for analytics snippets in the page head (see CspHelper#csp_hashed). A nonce would
  #   make them look new to Turbolinks, which would run them again on every visit.
  module ContentSecurityPolicy
    # Sent by enact/csp_nonce.js. The browser keeps applying the first page's policy through
    # Turbolinks visits and AJAX updates, so later responses have to reuse that page's nonce. Other
    # sites can't send a custom header without CORS permission, which we don't give.
    NONCE_HEADER = 'HTTP_X_CSP_NONCE'
    NONCE_FORMAT = %r{\A[A-Za-z0-9+/]{22}==\z}

    HASHES_KEY = 'enact.csp_script_hashes'
    GOOGLE_KEY = 'enact.csp_google'

    GOOGLE_SCRIPT = ['https://*.googletagmanager.com'].freeze
    GOOGLE_CONNECT = ['https://*.google-analytics.com', 'https://*.analytics.google.com',
                      'https://*.googletagmanager.com'].freeze
    GOOGLE_FRAME = ['https://www.googletagmanager.com'].freeze

    module_function

    def nonce(request)
      sent = request.get_header(NONCE_HEADER).to_s
      sent.match?(NONCE_FORMAT) ? sent : SecureRandom.base64(16)
    end

    # The methods below take the policy's context: the controller, or the request when no
    # controller ran. They are called after the page has rendered.

    def script_sources(context)
      env = env_for(context)
      sources = ["'self'", *env[HASHES_KEY]]
      sources.concat(GOOGLE_SCRIPT) if env[GOOGLE_KEY]
      # The file uploader's template library builds functions from strings.
      sources << "'unsafe-eval'" if signed_in?(context)
      sources
    end

    # Hyrax's dashboard and forms rely on onclick attributes, which nonces can't cover.
    #
    # This and unsafe-eval go by signed-in or not, rather than by page, because Turbolinks keeps
    # the first page's policy.
    def script_attr_sources(context)
      signed_in?(context) ? ["'unsafe-inline'"] : ["'none'"]
    end

    def connect_sources(context)
      ["'self'", *(GOOGLE_CONNECT if env_for(context)[GOOGLE_KEY])]
    end

    def frame_sources(context)
      # The video hosts are the ones VideoEmbedBehavior accepts.
      ["'self'", 'https://www.youtube.com', 'https://youtube.com', 'https://player.vimeo.com',
       *(GOOGLE_FRAME if env_for(context)[GOOGLE_KEY])]
    end

    # Allows the inline scripts in this HTML by hash.
    def allow_scripts(request, html)
      hashes = (request.env[HASHES_KEY] ||= [])
      html.to_s.scan(%r{<script(?![^>]*\bsrc=)[^>]*>(.*?)</script>}m) do |(body)|
        hashes << "'sha256-#{Digest::SHA256.base64digest(body)}'"
      end
      hashes.uniq!
    end

    def allow_google(request)
      request.env[GOOGLE_KEY] = true
    end

    # The nonce attribute for a `<script>` in a view, or nothing where there is no web request,
    # such as in an email.
    def nonce_attribute(view)
      controller = view.controller if view.respond_to?(:controller)
      request = controller.request if controller.respond_to?(:request)
      nonce = request.content_security_policy_nonce if request.respond_to?(:content_security_policy_nonce)
      nonce ? %( nonce="#{ERB::Util.html_escape(nonce)}").html_safe : '' # rubocop:disable Rails/OutputSafety
    end

    def env_for(context)
      (context.respond_to?(:request) ? context.request : context).env
    end

    def signed_in?(context)
      context.respond_to?(:current_user) && context.current_user.present?
    end

    # Prepended to Rails' ERB handler.
    module TemplateNonce
      # ERB tags are matched first, and left alone, so a "<script" in Ruby code or a comment is too.
      SCRIPT_TAG = /<%.*?%>|<script(?=[\s>])(?![^>]*\b(?:nonce|src)=)/m
      NONCED = '<script<%= HykuKnapsack::ContentSecurityPolicy.nonce_attribute(self) %>'
      HASHED_INSTEAD = %r{shared/_(ga4?|matomo)\b}

      def call(template, source)
        super(template, html?(template) ? add_nonces(source) : source)
      end

      private

      def html?(template)
        format = template.format if template.respond_to?(:format)
        return false unless format.nil? || format.to_s == 'html'

        identifier = template.identifier if template.respond_to?(:identifier)
        !identifier.to_s.match?(HASHED_INSTEAD)
      end

      def add_nonces(source)
        source.gsub(SCRIPT_TAG) { |match| match.start_with?('<%') ? match : NONCED }
      end
    end
  end
end
