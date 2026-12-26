# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'default Bulkrax field mappings' do
  let(:mappings) { Hyku.default_bulkrax_field_mappings['Bulkrax::CsvParser'] }
  let(:properties) { YAML.safe_load(File.read(EnactCompoundNormalization::PROFILE_PATH))['properties'] }

  it 'maps a CSV column to every member of every compound in the M3 profile' do
    expected = properties.flat_map do |key, config|
      Array(config.dig('available_on', 'properties')).map { |compound| [compound, config['name'] || key] }
    end
    mapped = mappings.select { |_, config| config['object'] }.map { |key, config| [config['object'], config['name'] || key] }

    expect(expected).not_to be_empty
    expect(expected - mapped).to be_empty
  end

  it 'does not split fields that hold a single value' do
    %w[description date_created publisher extent].each do |field|
      expect(properties.dig(field, 'cardinality', 'maximum')).to eq(1)
      expect(mappings[field]).to include('from' => [field], 'split' => false)
    end
  end
end
