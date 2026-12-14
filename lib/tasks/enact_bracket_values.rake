# frozen_string_literal: true

namespace :enact do
  desc 'Blank the literal "[]" values left by CSV imports, and reindex. Dry run unless APPLY=true. TENANT=<cname>'
  task clean_bracket_values: :environment do
    tenant = ENV.fetch('TENANT')
    apply = ActiveModel::Type::Boolean.new.cast(ENV.fetch('APPLY', 'false')) || false
    result = Enact::BracketValueCleanup.clean_tenant(cname: tenant, apply:)

    result.cleaned.each { |label, fields| puts "#{apply ? 'cleaned' : 'would clean'} #{label}: #{fields.join(', ')}" }
    result.suspect.each { |label, fields| puts "check by hand #{label}: #{fields.join(', ')} looks like a stored array" }
    result.failed.each { |label, message| puts "FAILED #{label}: #{message}" }

    puts "#{tenant}: #{result.cleaned.size} #{apply ? 'cleaned' : 'to clean'}, " \
         "#{result.suspect.size} to check by hand, #{result.failed.size} failed"
    puts 'Dry run, nothing was changed. Re-run with APPLY=true to apply.' unless apply
    abort if result.failed.any?
  end
end
