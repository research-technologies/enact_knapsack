# frozen_string_literal: true

module Enact
  # Compound sub-fields that only apply when a sibling field in the same row has
  # a given value, such as a relationship's "Other" wording, which only means
  # anything once the type is "Other". The form hides them otherwise (see
  # hyrax/compounds/_compound_row and enact/compound_conditions.js).
  #
  # Kept here rather than in the metadata profile: Hyrax::CompoundSchema only
  # passes through the form keys it knows, and the profile is stored per tenant,
  # so a new key there would need a schema change and a profile upload in each.
  module CompoundFieldConditions
    OTHER_RELATIONSHIP = { field: 'type', value: 'other' }.freeze

    SHOWN_WHEN = {
      relationships: {
        'type_other' => OTHER_RELATIONSHIP,
        'type_other_inverse' => OTHER_RELATIONSHIP
      }
    }.freeze

    # @return [Hash{Symbol=>String}, nil] the sibling field and value that the
    #   sub-field depends on, or nil when it is always shown
    def self.shown_when(compound_name, sub_property)
      SHOWN_WHEN.dig(compound_name.to_sym, sub_property.to_s)
    end

    # Whether to show the sub-field when the form first loads. A field that
    # already holds a value stays visible whatever its sibling says, so stored
    # data is never hidden from the person editing it.
    #
    # @param row_value [#call] looks up a value in the row by sub-property name
    def self.shown?(compound_name, sub_property, row_value)
      condition = shown_when(compound_name, sub_property)
      return true if condition.nil?

      row_value.call(sub_property).present? || row_value.call(condition[:field]).to_s == condition[:value]
    end
  end
end
