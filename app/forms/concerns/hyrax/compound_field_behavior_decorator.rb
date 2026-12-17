# frozen_string_literal: true

module Hyrax
  # OVERRIDE Hyrax v5.2.0 Hyrax::CompoundFieldBehavior to store a compound's `datepicker`
  # members in one format (see Enact::PartialDate). Bulkrax saves through the same form, so this
  # covers imports too. A value that isn't a date is left for
  # Hyrax::CompoundEntryValidationDecorator to reject, and so the depositor sees what they typed.
  module CompoundFieldBehaviorDecorator
    private

    def compound_attributes_populator(as:, **options)
      super
      name = as.to_s.delete_suffix('_attributes')
      return unless respond_to?(name)

      definition = Hyrax::CompoundSchema.for(model).definition_for(name) || {}
      keys = definition.fetch(:subproperties, {}).select { |_key, spec| spec[:type] == 'datepicker' }.keys
      return if keys.empty?

      rows = Array(public_send(name)).map do |row|
        row.to_h { |key, value| [key, keys.include?(key.to_s) ? Enact::PartialDate.normalize(value) : value] }
      end
      public_send(:"#{name}=", rows)
    end
  end
end

Hyrax::CompoundFieldBehavior.prepend(Hyrax::CompoundFieldBehaviorDecorator)
