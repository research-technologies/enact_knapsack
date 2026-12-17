# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Enact::BracketValueCleanup do
  let(:orm_class) { Valkyrie::Persistence::Postgres::ORM::Resource }
  let(:metadata) do
    {
      'title' => ['A work'], 'context_statement' => ['[]'], 'keyword' => ['[]', 'art'], 'creator' => [],
      'rights' => [{ 'license' => nil, 'statement' => '[]' }],
      'dates' => [{ 'type' => 'Created', 'information' => '[]' }]
    }
  end
  let!(:record) { orm_class.create!(internal_resource: 'Portfolio', metadata:) }

  before { allow(Hyrax.index_adapter).to receive(:save) }

  it 'only reports by default' do
    result = described_class.new.call

    expect(result.cleaned["Portfolio #{record.id}"]).to contain_exactly('context_statement', 'keyword', 'rights', 'dates')
    expect(record.reload.metadata).to eq(metadata)
    expect(Hyrax.index_adapter).not_to have_received(:save)
  end

  it 'removes the bracket values, keeps everything else, and reindexes' do
    described_class.new(apply: true).call

    expect(record.reload.metadata).to eq(
      'title' => ['A work'], 'keyword' => ['art'], 'creator' => [], 'rights' => [],
      'dates' => [{ 'type' => 'Created', 'information' => nil }]
    )
    expect(Hyrax.index_adapter).to have_received(:save).once
    expect(described_class.new.call.cleaned).not_to have_key("Portfolio #{record.id}")
  end

  it 'leaves the record alone when reindexing fails' do
    allow(Hyrax.index_adapter).to receive(:save).and_raise('solr down')

    expect(described_class.new(apply: true).call.failed["Portfolio #{record.id}"]).to include('solr down')
    expect(record.reload.metadata).to eq(metadata)
  end

  it 'reports stored arrays without changing them' do
    mangled = orm_class.create!(internal_resource: 'Portfolio', metadata: { 'extent' => ['["a", "b"]'] })

    expect(described_class.new(apply: true).call.suspect).to eq("Portfolio #{mangled.id}" => ['extent'])
    expect(mangled.reload.metadata).to eq('extent' => ['["a", "b"]'])
  end
end
