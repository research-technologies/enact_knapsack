#!/usr/bin/env ruby

require 'open3'
DIR = File.dirname(__FILE__)

def service_wait(address)
  run_command("#{DIR}/service-wait.sh #{address}")
end

def run_command(command)
  stdout, stderr, status = Open3.capture3(command)
  raise stderr unless status.success?
  puts stdout
  stdout
end

def pending_migrations?
  _stdout, _stderr, status = Open3.capture3('bundle exec rails db:abort_if_pending_migrations')
  !status.success?
end

begin
  db_host = ENV['DB_HOST']
  db_port = ENV['DB_PORT']
  solr_host = ENV['SOLR_HOST']
  solr_port = ENV['SOLR_PORT']

  service_wait("#{db_host}:#{db_port}")
  service_wait("#{solr_host}:#{solr_port}")

  if pending_migrations?
    run_command('bundle exec rails db:create')
    run_command('bundle exec rails db:migrate')
    run_command('bundle exec rails db:seed')
  end
rescue => e
  puts "An error occurred: #{e.message}"
  exit 1
end

puts 'all migrations have been run'
