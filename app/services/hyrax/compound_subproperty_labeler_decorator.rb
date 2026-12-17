# frozen_string_literal: true

module Hyrax
  # OVERRIDE Hyrax v5.2.0 Hyrax::CompoundSubpropertyLabeler to write out `datepicker` members,
  # e.g. "14 December 2026" or "September 2026". Covers work pages and the deposit wizard's review.
  module CompoundSubpropertyLabelerDecorator
    def label_for(spec, value)
      return super unless spec && spec[:type].to_s == 'datepicker'

      Enact::PartialDate.parse(value)&.to_long || super
    end
  end
end

Hyrax::CompoundSubpropertyLabeler.singleton_class.prepend(Hyrax::CompoundSubpropertyLabelerDecorator)
