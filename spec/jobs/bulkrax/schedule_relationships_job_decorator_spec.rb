# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Bulkrax::ScheduleRelationshipsJobDecorator do
  let(:pending) { double('pending', exists?: waiting, count: waiting ? 1 : 0) }
  let(:importer) { double('importer', entries: double(left_outer_joins: double(where: pending)), last_run: double(id: 7, parents: ['parent-1'])) }
  let(:link_job) { Bulkrax.relationship_job_class.constantize }

  before do
    allow(Bulkrax::Importer).to receive(:find).with(1).and_return(importer)
    allow(Enact::ImportedRelationships).to receive(:resolve)
    allow(link_job).to receive(:perform_later)
  end

  context 'when every row has been imported' do
    let(:waiting) { false }

    it 'resolves relationships before queueing the parent/child jobs' do
      Bulkrax::ScheduleRelationshipsJob.new.perform(importer_id: 1)

      expect(Enact::ImportedRelationships).to have_received(:resolve).with(importer).ordered
      expect(link_job).to have_received(:perform_later).with(parent_identifier: 'parent-1', importer_run_id: 7).ordered
    end
  end

  context 'when rows are still waiting' do
    let(:waiting) { true }

    it 'only reschedules' do
      job = Bulkrax::ScheduleRelationshipsJob.new
      expect(job).to receive(:reschedule).once.with(1)

      job.perform(importer_id: 1)

      expect(Enact::ImportedRelationships).not_to have_received(:resolve)
      expect(link_job).not_to have_received(:perform_later)
    end
  end
end
