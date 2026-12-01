# frozen_string_literal: true

require File.expand_path("../test_helper", __dir__)

# Renders the macros through Redmine's own text formatting, as a wiki page would.
if defined?(Redmine::HelperTest)
  class SaunaMacrosRenderTest < Redmine::HelperTest
    include ApplicationHelper
    include ERB::Util

    def setup
      super
      User.current = nil
    end

    def render(text, formatting = "textile")
      with_settings(text_formatting: formatting) { textilizable(text) }
    end

    def test_macros_are_registered
      macros = Redmine::WikiFormatting::Macros.available_macros
      assert macros.key?(:sauna_heater)
      assert macros.key?(:sauna_temp)
      assert_equal "Sauna Macros", Redmine::Plugin.find(:redmine_sauna_macros).name
    end

    def test_sauna_temp_inline
      html = render("Set the stove to {{sauna_temp(194F)}} tonight.")
      assert_include '<span class="sauna-macro sauna-temp" title="194 °F = 90 °C, rounded to the nearest whole degree">194 °F (90 °C)</span>', html
      assert_include "tonight.", html
    end

    def test_sauna_temp_only
      assert_include ">176 °F</span>", render("{{sauna_temp(80C, only)}}")
    end

    def test_sauna_heater_box
      html = render("{{sauna_heater(6, 5, 7, ft)}}")
      assert_include '<div class="sauna-macro sauna-heater">', html
      assert_match %r{Sauna heater: <strong>[\d.]+–[\d.]+ kW electric heater</strong>}, html
      assert_include "Room 6 × 5 × 7 ft: 210 cu ft.", html
    end

    def test_sauna_heater_options
      html = render("{{sauna_heater(2.4, 2, 2.2, m, heater=wood, log=yes)}}")
      assert_include "wood-burning stove rated for at least", html
      assert_include "Bare log walls soak up heat", html
    end

    def test_bad_input_shows_redmine_macro_error
      html = render("{{sauna_heater(60, 5, 7, ft)}}")
      assert_include "Error executing the", html
      assert_include "Check the length", html
      assert_include "Error executing the", render("{{sauna_temp(hot)}}")
    end

    def test_works_with_common_mark
      html = render("Heat to {{sauna_temp(90C)}}.", "common_mark")
      assert_include "90 °C (194 °F)", html
    end

    def test_output_is_escaped
      html = render("{{sauna_temp(<b>1F)}}")
      assert_not_include "<b>1", html
    end
  end
end
