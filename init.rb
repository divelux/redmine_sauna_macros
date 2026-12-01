# frozen_string_literal: true

require "sauna_planner"
require File.expand_path("lib/redmine_sauna_macros", __dir__)
require File.expand_path("lib/redmine_sauna_macros/formatter", __dir__)
require File.expand_path("lib/redmine_sauna_macros/view", __dir__)
require File.expand_path("lib/redmine_sauna_macros/hooks", __dir__)

Redmine::Plugin.register :redmine_sauna_macros do
  name "Sauna Macros"
  author "DIVELUX"
  description "Wiki macros for sauna builders and users: {{sauna_heater(...)}} sizes an electric sauna heater " \
              "(kW range) or a wood stove (room volume) from the hot room's size, and {{sauna_temp(...)}} " \
              "converts sauna temperatures between Fahrenheit and Celsius."
  version RedmineSaunaMacros::VERSION
  url "https://github.com/divelux/redmine_sauna_macros"
  author_url "https://diveluxsaunahat.com/pages/sauna-tools"
  requires_redmine version_or_higher: "5.0.0"
end

Redmine::WikiFormatting::Macros.register do
  desc <<~DESC
    Sauna heater size from the room's inside size. Examples:

      {{sauna_heater(6, 5, 7, ft)}}
      {{sauna_heater(2, 1.8, 2.1, m, glass=1.2)}}
      {{sauna_heater(7, 6, 7, ft, glass=12, stone=20, log=yes)}}
      {{sauna_heater(2.4, 2, 2.2, m, heater=wood)}}

    Length, width and height of the hot room, then the unit: ft (default) or m.
    Options: glass= and stone= are uninsulated areas (sq ft, or m² with m),
    log=yes for bare log walls, heater=wood for a wood-burning stove.
    Uses the heater makers' published rules (Harvia, HUUM), the same method as
    the sauna_planner gem.
  DESC
  macro :sauna_heater do |_obj, args|
    args, options = extract_macro_options(args, :glass, :stone, :log, :heater)
    result = RedmineSaunaMacros::Formatter.heater(args, options)
    RedmineSaunaMacros::View.heater(self, result)
  end

  desc <<~DESC
    Converts a sauna temperature between Fahrenheit and Celsius. Examples:

      {{sauna_temp(194F)}}   -> 194 °F (90 °C)
      {{sauna_temp(80C)}}    -> 80 °C (176 °F)
      {{sauna_temp(80C, only)}} -> 176 °F

    Rounded to the nearest whole degree.
  DESC
  macro :sauna_temp do |_obj, args|
    result = RedmineSaunaMacros::Formatter.temp(args[0], args[1])
    RedmineSaunaMacros::View.temp(self, result)
  end
end
