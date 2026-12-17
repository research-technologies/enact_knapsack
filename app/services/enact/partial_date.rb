# frozen_string_literal: true

module Enact
  # A date known to the year, the month or the day, held as `2026`, `2026-09` or `2026-09-15`
  # so that stored values sort as text and say how precise they are.
  #
  # Also reads `9/2026`, `15/9/2026` and the same with dashes, always as day, month, year; and
  # `9/26` and `15/9/26`. Not `15-09-26`, which could as well be a shortened 2015-09-26.
  # Anything else isn't a date: `circa 1920` is 1920 with "circa" in the row's information field.
  class PartialDate
    FORMATS = [
      /\A(?<year>\d{4})(-(?<month>\d{2})(-(?<day>\d{2}))?)?\z/,
      %r{\A((?<day>\d{1,2})/)?(?<month>\d{1,2})/(?<year>\d{4})\z},
      /\A((?<day>\d{1,2})-)?(?<month>\d{1,2})-(?<year>\d{4})\z/,
      %r{\A((?<day>\d{1,2})/)?(?<month>\d{1,2})/(?<year>\d{2})\z}
    ].freeze

    # Two-digit years from here on are 19xx and earlier ones 20xx. Later than Excel's 30, as
    # this repository holds current work rather than historical material.
    FIRST_YEAR_OF_1900S = 50

    # @return [PartialDate, nil] nil unless the value is a real date in one of the formats
    def self.parse(value)
      text = value.to_s.strip
      match = FORMATS.lazy.filter_map { |format| format.match(text) }.first
      return unless match

      parts = match.named_captures.values_at('year', 'month', 'day').compact.map(&:to_i)
      parts[0] += parts[0] < FIRST_YEAR_OF_1900S ? 2000 : 1900 if match[:year].size == 2
      new(parts) if Date.valid_date?(*parts, *[1, 1].drop(parts.size - 1))
    end

    # @return [Object] the stored form of a date, or the value untouched if it isn't one
    def self.normalize(value)
      parse(value)&.to_s || value
    end

    # @return [Object] a date as the form shows it, or the value untouched if it isn't one
    def self.display(value)
      parse(value)&.to_display || value
    end

    attr_reader :parts

    # @param parts [Array<Integer>] year, then month and day as far as they are known
    def initialize(parts)
      @parts = parts
    end

    def to_s
      format(['%04d', '%02d', '%02d'].first(parts.size).join('-'), *parts)
    end

    # `15/09/2026`, `09/2026` or `2026`, which .parse reads back as the same date.
    def to_display
      to_s.split('-').reverse.join('/')
    end

    # `15 September 2026`, `September 2026` or `2026`, for reading rather than typing.
    def to_long
      pattern = ['%Y', '%B %Y', '%-d %B %Y'][parts.size - 1]
      I18n.l(Date.new(*parts), format: pattern)
    end

    # Compares only as far as both dates go, so September 2026 isn't before 15 September 2026.
    def before?(other)
      shared = [parts.size, other.parts.size].min
      (parts.first(shared) <=> other.parts.first(shared)).negative?
    end
  end
end
