# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Enact::ImportedRelationships do
  let(:orm_class) { Valkyrie::Persistence::Postgres::ORM::Resource }
  let(:parser) { double('parser', work_identifier: 'bulkrax_identifier', work_identifier_search_field: 'bulkrax_identifier_tesim') }
  let(:entries) { [] }
  let(:importer) { double('importer', parser:, entries: double('entries')) }

  before do
    allow(importer.entries).to receive(:find_each) { |&block| entries.each(&block) }
    allow(Hyrax.index_adapter).to receive(:save)
    allow(Bulkrax.object_factory).to receive(:search_by_property) do |value:, **|
      orm_class.where("metadata -> 'bulkrax_identifier' ->> 0 = ?", value).first
    end
  end

  def import(identifier, *items)
    relationships = items.map { |item| { 'item' => item, 'type' => 'references', 'note' => 'kept' } }
    entries << double('entry', identifier:, parsed_metadata: { 'relationships_attributes' => relationships.each_with_index.to_h { |r, i| [i.to_s, r] } })
    orm_class.create!(internal_resource: 'PortfolioArtefact',
                      metadata: { 'title' => [identifier], 'bulkrax_identifier' => [identifier], 'relationships' => relationships })
  end

  def items(record)
    record.reload.metadata['relationships'].pluck('item')
  end

  it 'resolves a later row, and rows that name each other' do
    first = import('row-1', 'row-2')
    second = import('row-2', 'row-1')

    described_class.resolve(importer)

    expect(items(first)).to eq([second.id])
    expect(items(second)).to eq([first.id])
    expect(first.metadata).to include('title' => ['row-1'], 'relationships' => [include('type' => 'references', 'note' => 'kept')])
    expect(Hyrax.index_adapter).to have_received(:save).twice
  end

  it 'leaves URLs and work ids alone, without saving' do
    target = import('row-1')
    source = import('row-2', 'https://example.org/row-1', target.id)

    expect(Rails.logger).not_to receive(:warn)
    expect { described_class.resolve(importer) }.not_to(change { source.reload.attributes })
    expect(Hyrax.index_adapter).not_to have_received(:save)
  end

  it 'logs a reference that matches nothing and keeps it' do
    source = import('row-1', 'typo')

    expect(Rails.logger).to receive(:warn).with(/row-1 refers to "typo"/)
    described_class.resolve(importer)
    expect(items(source)).to eq(['typo'])
  end

  it 'carries on after a row that fails' do
    import('row-1', 'row-3')
    second = import('row-2', 'row-3')
    third = import('row-3')
    calls = 0
    allow(Hyrax.index_adapter).to receive(:save) { raise 'solr down' if (calls += 1) == 1 }

    expect(Rails.logger).to receive(:error).with(/row-1: RuntimeError: solr down/)
    described_class.resolve(importer)
    expect(items(second)).to eq([third.id])
  end
end
