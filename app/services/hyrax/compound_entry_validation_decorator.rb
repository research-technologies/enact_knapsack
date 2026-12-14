# frozen_string_literal: true

module Hyrax
  # OVERRIDE Hyrax v5.2.0 Hyrax::CompoundEntryValidation to reject a compound row
  # with a `datepicker` value that isn't a date (see Enact::PartialDate), or whose end date
  # precedes its start date. The `dates` compound requires `start_date` and leaves `end_date`
  # optional, but nothing enforced the order.
  #
  # CONTRIBUTE BACK: the generic form of this is a profile-declared rule, e.g.
  #
  #   dates:
  #     validations:
  #       - { type: ordered, before: start_date, after: end_date }
  #
  # carried through CompoundSchema#normalize_definition into the definition hash, so
  # any compound with two comparable fields (award dates, embargo ranges) gets the
  # same check. This override hardcodes the two field names instead, which is why it
  # stays in Enact until that lands upstream.
  #
  # The `end_before_start` and `invalid_date` messages under `hyrax.compound_fields.errors` in
  # config/locales/enact_compound_fields.en.yml go with it; the sub-property labels
  # in that file do not.
  module CompoundEntryValidationDecorator
    START_KEY = 'start_date'
    END_KEY = 'end_date'

    def violations
      # Defer to Hyrax while a row is still missing a required field: reporting
      # both "start date is required" and "end date is before start" for the same
      # row is noise, and there is nothing to compare anyway.
      existing = super
      return existing if existing.any?

      invalid = invalid_date_keys
      return [{ type: :invalid_date, missing: invalid }] if invalid.any?

      out_of_order_rows.any? ? [{ type: :end_before_start, missing: [END_KEY] }] : []
    end

    private

    # `missing:` carries these to the message, as Hyrax fills %{fields} from it.
    def invalid_date_keys
      date_keys = definition.fetch(:subproperties, {}).select { |_key, spec| spec[:type] == 'datepicker' }.keys
      date_keys.select do |key|
        populated_rows.any? do |row|
          value = row[key] || row[key.to_sym]
          value.present? && Enact::PartialDate.parse(value).nil?
        end
      end
    end

    def out_of_order_rows
      return [] unless compares_dates?

      populated_rows.select do |row|
        finish = Enact::PartialDate.parse(row[END_KEY] || row[END_KEY.to_sym])
        start = Enact::PartialDate.parse(row[START_KEY] || row[START_KEY.to_sym])

        finish && start && finish.before?(start)
      end
    end

    def compares_dates?
      subs = definition.fetch(:subproperties, {})
      subs.key?(START_KEY) && subs.key?(END_KEY)
    end
  end
end

Hyrax::CompoundEntryValidation.prepend(Hyrax::CompoundEntryValidationDecorator)
