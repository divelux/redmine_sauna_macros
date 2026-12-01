# frozen_string_literal: true

# Inside Redmine (plugins/redmine_sauna_macros/test) load Redmine's helper;
# on its own (rake test in this folder) only Minitest and the gem are needed.
redmine_helper = File.expand_path("../../../test/test_helper", __dir__)
if File.exist?("#{redmine_helper}.rb") && !ENV["SAUNA_STANDALONE"]
  require redmine_helper
else
  require "minitest/autorun"
  $LOAD_PATH.unshift File.expand_path("../lib", __dir__)
  require "redmine_sauna_macros"
  require "redmine_sauna_macros/formatter"
end
