# frozen_string_literal: true
# see https://github.com/kbrock/bundler-inject/tree/gem_path

# specify one or more ruby files in this directory to be injected into bundler
# you can use `gem` to add new gems, `override_gem` to change an existing gem
# or `ensure_gem` to make sure a gem is there w/o worrying about if it is an
# override or not

# OVERRIDE Bulkrax 9.5.1 Gemfile version constraint: requires 9.5.3 or a later 9.5 patch.
#   Remove once hyrax-webapp's Gemfile.lock has Bulkrax 9.5.3 or later.
override_gem "bulkrax", "~> 9.5.3"
