# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Qa::Authorities::Local do
  it "finds the knapsack's authorities, then Hyku's, wherever the process was started" do
    paths = Dir.mktmpdir { |dir| Dir.chdir(dir) { described_class.subauthorities_path } }

    expect(paths).to eq([HykuKnapsack::AUTHORITIES_PATH, Rails.root.join('config', 'authorities').to_s])
  end
end
