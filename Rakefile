# frozen_string_literal: true

# Stand-alone tests (no Redmine needed): bundle exec rake test
# Inside Redmine: bin/rails redmine:plugins:test NAME=redmine_sauna_macros
require "rake/testtask"

Rake::TestTask.new(:test) do |t|
  ENV["SAUNA_STANDALONE"] = "1"
  t.libs << "lib" << "test"
  t.test_files = FileList["test/unit/**/*_test.rb"]
  t.warning = false
end

task default: :test
