# frozen_string_literal: true

module Enact
  # Rejects an imported row whose compounds hold a value outside the list its M3 member
  # declares (`type: controlled`, with an `authority:` or inline `values:`). Nothing else
  # does: the form only offers valid terms, and Hyrax checks just that required members are
  # present.
  #
  # Import only, on purpose. Retired terms stay in the authorities so that works already using
  # them keep working, and checking in the form would stop those works being saved.
  class ControlledCompoundValues
    class InvalidValueError < StandardError; end

    # @param parsed_metadata [Hash] a Bulkrax entry's, with compounds under `<name>_attributes`
    # @raise [InvalidValueError] naming every bad value in the row
    def self.validate!(parsed_metadata)
      problems = new(parsed_metadata).problems
      raise InvalidValueError, problems.join('; ') if problems.any?
    end

    def initialize(parsed_metadata)
      @parsed_metadata = parsed_metadata
    end

    # @return [Array<String>]
    def problems
      controlled_members.flat_map do |compound, member, config|
        values(compound, member).filter_map do |value|
          state = state_of(value, config)
          "#{compound} #{member} #{value.inspect} is #{state}" unless state == :active
        end
      end
    end

    private

    # [compound, member key, member config] for each controlled member in the profile.
    def controlled_members
      Bulkrax::CsvEntryDecorator.profile_properties.flat_map do |key, config|
        next [] unless config['type'] == 'controlled'

        Array(config.dig('available_on', 'properties')).map { |compound| [compound, config['name'] || key, config] }
      end
    end

    def values(compound, member)
      entries = @parsed_metadata["#{compound}_attributes"]
      return [] unless entries.is_a?(Hash)

      entries.values.filter_map { |entry| entry[member].presence }.uniq
    end

    def state_of(value, config)
      return config['values'].include?(value) ? :active : 'not a recognised value' if config['values']

      term = Qa::Authorities::Local.subauthority_for(config['authority']).all.find { |candidate| candidate['id'].to_s == value }
      return 'not a recognised value' unless term

      term.fetch('active', true) ? :active : 'no longer active'
    end
  end
end
