# frozen_string_literal: true

require File.expand_path("../hyrax-webapp/spec/rails_helper.rb", __dir__)
require File.expand_path("../hyrax-webapp/spec/spec_helper.rb", __dir__)

# Hyku's Solr setup hook runs before the hook that sets its WebMock allow-list, so requests must be open until then.
WebMock.allow_net_connect!
