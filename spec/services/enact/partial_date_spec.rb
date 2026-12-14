# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Enact::PartialDate do
  {
    '2026' => '2026', '2026-09' => '2026-09', '2026-09-15' => '2026-09-15', ' 2026 ' => '2026',
    '09-2026' => '2026-09', '9/2026' => '2026-09',
    '03/04/2026' => '2026-04-03', '3/4/2026' => '2026-04-03', '29/02/2024' => '2024-02-29',
    '03-04-2026' => '2026-04-03', '03/04/26' => '2026-04-03', '09/26' => '2026-09', '9/26' => '2026-09',
    '31/12/49' => '2049-12-31', '1/1/50' => '1950-01-01'
  }.each do |value, stored|
    it "stores #{value.inspect} as #{stored}" do
      expect(described_class.normalize(value)).to eq(stored)
    end
  end

  # 04/13/2026 is month-first, so under the UK rule there is no month 13.
  ['circa 1920', '1920s', '04/13/2026', '2026-13', '2026-02-30', '2026/04/03', '04-13-2026', '03-04-26', '03/04-2026', '09-26', '13/26', 'Sep-26', "2026\nx"].each do |value|
    it "leaves #{value.inspect} alone, as it isn't a date" do
      expect(described_class.parse(value)).to be_nil
      expect(described_class.normalize(value)).to eq(value)
    end
  end

  it 'shows dates day first, in a form that reads back as the same date' do
    { '2026-09-05' => '05/09/2026', '2026-09' => '09/2026', '2026' => '2026' }.each do |stored, shown|
      expect(described_class.display(stored)).to eq(shown)
      expect(described_class.normalize(shown)).to eq(stored)
    end
    expect(['circa 1920', nil].map { |value| described_class.display(value) }).to eq(['circa 1920', nil])
  end

  it 'leaves blanks alone' do
    expect([nil, ''].map { |value| described_class.normalize(value) }).to eq([nil, ''])
  end
end
