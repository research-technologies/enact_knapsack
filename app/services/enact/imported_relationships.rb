# frozen_string_literal: true

module Enact
  # Second pass over a finished import, for relationships whose `item` names a row that had
  # not been imported when the row itself was (a later row, or two rows naming each other).
  # CsvEntryDecorator resolves the rest as each row is built.
  #
  # Works have no optimistic locking, so saving a whole work here could undo a change another
  # job is making to it. Only the relationships are written, to the locked row.
  class ImportedRelationships
    def self.resolve(importer)
      new(importer).resolve
    end

    # The id of the work a relationship `item` refers to by source identifier, or nil when
    # it is a URL or matches nothing.
    def self.work_id_for(reference, parser:)
      reference = reference.to_s.strip
      return if reference.match?(%r{\Ahttps?://}i)

      imported_work_id(reference, parser:)
    end

    # The id of the work imported under a source identifier, by this import or an earlier
    # one. An exact match, or nil.
    def self.imported_work_id(identifier, parser:)
      return if identifier.blank?

      Bulkrax.object_factory.search_by_property(
        value: identifier, name_field: parser.work_identifier, search_field: parser.work_identifier_search_field
      )&.id&.to_s
    end

    def initialize(importer)
      @importer = importer
    end

    # One bad row must not stop the others, nor the parent/child linking that follows.
    def resolve
      @importer.entries.find_each do |entry|
        resolve_entry(entry) if relationships?(entry)
      rescue StandardError => e
        Rails.logger.error("ImportedRelationships: #{entry.identifier}: #{e.class}: #{e.message}")
      end
    end

    private

    def relationships?(entry)
      items = entry.parsed_metadata.to_h[Bulkrax::CsvEntryDecorator::RELATIONSHIPS_ATTRS_KEY]
      items.is_a?(Hash) && items.values.any? { |item| item[member].present? }
    end

    def resolve_entry(entry)
      work_id = self.class.imported_work_id(entry.identifier, parser:)
      record = orm_class.find_by(id: work_id) if work_id
      return unless record

      reindex(work_id) if update(record, entry)
    end

    # @return [Boolean] whether anything was resolved
    def update(record, entry)
      record.with_lock do
        current = Array.wrap(record.metadata['relationships'])
        resolved = current.map { |relationship| resolve_relationship(relationship, entry) }
        next false if resolved == current

        record.update!(metadata: record.metadata.merge('relationships' => resolved))
      end
    end

    def resolve_relationship(relationship, entry)
      item = relationship[member]
      return relationship if item.blank? || item.match?(%r{\Ahttps?://}i) || orm_class.exists?(id: item)

      target = self.class.work_id_for(item, parser:)
      return relationship.merge(member => target) if target

      Rails.logger.warn("ImportedRelationships: #{entry.identifier} refers to #{item.inspect}, which matches no work")
      relationship
    end

    def reindex(work_id)
      Hyrax.index_adapter.save(resource: Hyrax.query_service.find_by(id: work_id))
    end

    def member
      Bulkrax::CsvEntryDecorator::RELATIONSHIP_MEMBER
    end

    def parser
      @parser ||= @importer.parser
    end

    def orm_class
      Valkyrie::Persistence::Postgres::ORM::Resource
    end
  end
end
