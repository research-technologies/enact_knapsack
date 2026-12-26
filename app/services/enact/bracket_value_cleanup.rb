# frozen_string_literal: true

module Enact
  # Repairs works imported before HasMatchersDecorator#single_metadata was fixed, when a blank
  # CSV cell on a `split:` mapping was stored as the literal string "[]".
  #
  # Edits the stored JSON rather than going through the resource, because a resource only has
  # accessors for the schema version it was saved with. Acts on the current tenant; the
  # .clean_tenant entry point switches to a tenant by cname first.
  class BracketValueCleanup
    BLANK = '[]'
    # A delimited value stored through Array#to_s, e.g. '["a", "b"]'. Reported, never changed:
    # it can't be told apart from text somebody typed.
    MANGLED = /\A\["(.*)"\]\z/m

    Result = Struct.new(:cleaned, :suspect, :failed, keyword_init: true)

    def self.clean_tenant(cname:, apply: false)
      AccountElevator.switch!(cname)
      new(apply:).call
    end

    def initialize(apply: false)
      @apply = apply
    end

    # @return [Result] each member maps a resource's "Model id" to field names (or to an error message)
    def call
      result = Result.new(cleaned: {}, suspect: {}, failed: {})
      candidates.find_each { |record| process(record, result) }
      result
    end

    private

    def candidates
      # strpos, not LIKE: the second needle contains a backslash, which LIKE treats as an escape
      orm_class.where('strpos(metadata::text, ?) > 0 OR strpos(metadata::text, ?) > 0', '"[]"', '"[\\"')
    end

    def orm_class
      Valkyrie::Persistence::Postgres::ORM::Resource
    end

    def process(record, result)
      label = "#{record.internal_resource} #{record.id}"
      suspect = record.metadata.select { |_, value| mangled?(value) }.keys
      result.suspect[label] = suspect if suspect.any?

      cleaned = clean_metadata(record.metadata)
      fields = record.metadata.keys.reject { |key| cleaned[key] == record.metadata[key] }
      return if fields.empty?

      update(record, cleaned) if @apply
      result.cleaned[label] = fields
    rescue StandardError => e
      result.failed[label] = "#{e.class}: #{e.message}"
    end

    # The index save is inside the transaction so a work that can't be reindexed is left
    # untouched and gets picked up again by the next run.
    def update(record, metadata)
      record.transaction do
        record.update!(metadata:)
        resource = Hyrax.query_service.find_by(id: record.id)
        Hyrax.index_adapter.save(resource:) if indexable?(resource)
      end
    end

    def indexable?(resource)
      %i[work? collection? file_set?].any? { |type| resource.try(type) }
    end

    # Valkyrie stores every value as an array and omits unset single values, so a field left
    # with nothing is dropped; compounds keep their empty array.
    def clean_metadata(metadata)
      metadata.each_with_object({}) do |(key, value), cleaned|
        next cleaned[key] = value unless contains_blank?(value)

        entries = Array.wrap(value).map { |entry| clean_entry(entry) }.compact
        cleaned[key] = entries if entries.any? || Array.wrap(value).any?(Hash)
      end
    end

    def clean_entry(entry)
      return nil if entry == BLANK
      return entry unless entry.is_a?(Hash) && contains_blank?(entry)

      cleaned = entry.transform_values { |value| contains_blank?(value) ? nil : value }
      cleaned if cleaned.values.any?(&:present?)
    end

    def contains_blank?(value)
      case value
      when Hash then value.values.any? { |child| contains_blank?(child) }
      when Array then value.any? { |child| contains_blank?(child) }
      else value == BLANK
      end
    end

    def mangled?(value)
      case value
      when Hash then value.values.any? { |child| mangled?(child) }
      when Array then value.any? { |child| mangled?(child) }
      else value.is_a?(String) && value.match?(MANGLED)
      end
    end
  end
end
