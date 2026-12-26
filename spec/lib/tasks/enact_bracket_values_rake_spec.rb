# frozen_string_literal: true

require 'rails_helper'
require 'rake'

RSpec.describe 'enact:clean_bracket_values rake task' do
  let(:result) { Enact::BracketValueCleanup::Result.new(cleaned: { 'Portfolio 1' => ['extent'] }, suspect: {}, failed: {}) }

  before do
    Rake::Task.define_task(:environment)
    Rake.application.rake_require('tasks/enact_bracket_values', [HykuKnapsack::Engine.root.join('lib').to_s])
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('TENANT').and_return('demo.example.com')
  end

  it 'is a dry run by default' do
    expect(Enact::BracketValueCleanup).to receive(:clean_tenant).with(cname: 'demo.example.com', apply: false).and_return(result)

    expect { Rake::Task['enact:clean_bracket_values'].execute }
      .to output(/would clean Portfolio 1: extent.*1 to clean.*Dry run/m).to_stdout
  end

  it 'applies the changes with APPLY=true' do
    allow(ENV).to receive(:fetch).with('APPLY', 'false').and_return('true')
    expect(Enact::BracketValueCleanup).to receive(:clean_tenant).with(cname: 'demo.example.com', apply: true).and_return(result)

    expect { Rake::Task['enact:clean_bracket_values'].execute }.to output(/^cleaned Portfolio 1: extent/).to_stdout
  end
end
