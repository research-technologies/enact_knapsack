# frozen_string_literal: true

# OVERRIDE Bulkrax 9.5.2 to resolve `relationships` that name another row, once every row has
# been imported. It runs before super queues the parent/child jobs, so that they don't write to
# the same works at the same time.
module Bulkrax
  module ScheduleRelationshipsJobDecorator
    def perform(importer_id:)
      importer = Importer.find(importer_id)
      # The same check as super, which can't tell us its outcome until it has queued the jobs.
      pending = importer.entries.left_outer_joins(:latest_status).where(bulkrax_statuses: { status_message: nil })
      return reschedule(importer_id) if pending.exists?

      Enact::ImportedRelationships.resolve(importer)
      super
    end
  end
end

Bulkrax::ScheduleRelationshipsJob.prepend(Bulkrax::ScheduleRelationshipsJobDecorator)
