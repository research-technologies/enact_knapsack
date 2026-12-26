# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Hyrax::CompoundSubpropertyLabelerDecorator do
  def label(type, value)
    Hyrax::CompoundSubpropertyLabeler.label_for({ type: }, value)
  end

  it 'writes out dates as far as they are known' do
    expect(%w[2026-12-04 2026-09 2026].map { |date| label('datepicker', date) }).to eq(['4 December 2026', 'September 2026', '2026'])
  end

  it 'leaves anything else alone' do
    expect(label('datepicker', 'circa 1920')).to eq('circa 1920')
    expect(label('string', '2026-12-04')).to eq('2026-12-04')
  end
end
