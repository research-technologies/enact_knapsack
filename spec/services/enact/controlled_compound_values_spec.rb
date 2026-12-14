# frozen_string_literal: true

require 'rails_helper'

# Against the real M3 profile and authorities.
RSpec.describe Enact::ControlledCompoundValues do
  def problems(compound, *entries)
    described_class.new("#{compound}_attributes" => entries.each_with_index.to_h { |entry, i| [i.to_s, entry] }).problems
  end

  it 'accepts active terms and blanks for every controlled member' do
    expect(problems('relationships', { 'type' => 'references' }, { 'type' => 'pair-with' }, { 'type' => '' }, {})).to be_empty
    expect(problems('contributors', 'role' => 'researcher')).to be_empty
    expect(problems('dates', 'type' => 'Created')).to be_empty
    expect(problems('rights', 'statement' => 'http://rightsstatements.org/vocab/InC/1.0/', 'license' => '')).to be_empty
  end

  it 'rejects a retired term' do
    expect(problems('relationships', 'type' => 'derived-from')).to eq(['relationships type "derived-from" is no longer active'])
    expect(problems('rights', 'license' => 'https://spdx.org/licenses/AGPL-1.0.html')).to contain_exactly(/license .* is no longer active/)
  end

  it 'rejects an unknown term, matching ids exactly' do
    expect(problems('contributors', 'role' => 'Researcher')).to eq(['contributors role "Researcher" is not a recognised value'])
    expect(problems('dates', 'type' => 'created')).to eq(['dates type "created" is not a recognised value'])
    expect(problems('rights', 'statement' => 'In copyright')).to contain_exactly(/statement "In copyright" is not a recognised value/)
  end

  it 'accepts full and partial dates, and rejects anything else' do
    expect(problems('dates', { 'start_date' => '2024', 'end_date' => '09-2026' }, { 'start_date' => '03/04/2026', 'end_date' => '' })).to be_empty
    expect(problems('dates', 'start_date' => 'circa 1920')).to contain_exactly(/\Adates start_date "circa 1920" is not a date .*date_information/)
  end

  it 'names every bad value in one error' do
    metadata = { 'relationships_attributes' => { '0' => { 'type' => 'banana' }, '1' => { 'type' => 'source-of' } } }

    expect { described_class.validate!(metadata) }.to raise_error(
      described_class::InvalidValueError,
      'relationships type "banana" is not a recognised value; relationships type "source-of" is no longer active'
    )
  end
end
