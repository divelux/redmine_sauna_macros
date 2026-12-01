# frozen_string_literal: true

require File.expand_path("../test_helper", __dir__)

class SaunaMacrosFormatterTest < (defined?(ActiveSupport::TestCase) ? ActiveSupport::TestCase : Minitest::Test)
  F = RedmineSaunaMacros::Formatter

  # --- sauna_temp -----------------------------------------------------------

  def test_fahrenheit_to_celsius
    r = F.temp("194F")
    assert_equal 90, r[:to_value]
    assert_equal "C", r[:to_unit]
    assert_equal "194 °F (90 °C)", r[:text]
  end

  def test_celsius_to_fahrenheit
    assert_equal "80 °C (176 °F)", F.temp("80C")[:text]
    assert_equal "100 °C (212 °F)", F.temp("100 c")[:text]
  end

  def test_spellings_of_the_unit
    ["175F", "175 F", "175°F", "175 °F", "175 deg F", "175f"].each do |s|
      assert_equal "175 °F (79 °C)", F.temp(s)[:text], s
    end
    assert_equal "79.5 °C (175 °F)", F.temp("79,5C")[:text]
  end

  def test_only_mode
    assert_equal "176 °F", F.temp("80C", "only")[:text]
    assert_equal "90 °C", F.temp("194F", " ONLY ")[:text]
  end

  def test_negative_and_cold_plunge_values
    assert_equal "-4 °F (-20 °C)", F.temp("-4F")[:text]
    assert_equal "4 °C (39 °F)", F.temp("4C")[:text]
  end

  def test_rounds_like_javascript
    # 0.5 rounds up (Math.round), also for negative numbers
    assert_equal 1, F.js_round(0.5)
    assert_equal(-2, F.js_round(-2.5))
    assert_equal 39, F.temp("4C")[:to_value] # 39.2
  end

  def test_matches_the_gem_for_every_sauna_temperature
    (100..230).each do |f|
      c = F.temp("#{f}F")[:to_value]
      assert_equal ((f - 32) * 5.0 / 9 + 0.5).floor, c, "#{f}F"
    end
    (40..110).each do |c|
      assert_equal SaunaPlanner::Planner.c2f(c).round, F.temp("#{c}C")[:to_value], "#{c}C"
    end
  end

  def test_bad_temperatures
    ["", "hot", "194", "F194", "194K", "1e3F"].each do |s|
      assert_raises(F::Error, s.inspect) { F.temp(s) }
    end
    assert_raises(F::Error) { F.temp("-500F") }
    assert_raises(F::Error) { F.temp("-300C") }
    assert_raises(F::Error) { F.temp("80C", "both") }
  end

  # --- sauna_heater ---------------------------------------------------------

  def gem_result(l, w, h, extra = {})
    SaunaPlanner.heater({ length: l, width: w, height: h, glass: 0, masonry: 0, log: false, heater: "electric" }.merge(extra))
  end

  def test_feet_room_matches_gem
    f = F.heater(%w[6 5 7 ft])
    g = gem_result(6 * 0.3048, 5 * 0.3048, 7 * 0.3048)
    assert_equal g, f[:result]
    assert_equal "#{F.num_text(g[:kw][:low])}–#{F.num_text(g[:kw][:high])} kW electric heater", f[:answer]
    assert_equal "6 × 5 × 7 ft", f[:room]
    assert_includes f[:details].first, "210 cu ft"
  end

  def test_unit_defaults_to_feet
    assert_equal F.heater(%w[6 5 7 ft])[:result], F.heater(%w[6 5 7])[:result]
    assert_equal F.heater(%w[6 5 7 ft])[:result], F.heater(["6", "5", "7", "feet"])[:result]
  end

  def test_metric_room_with_glass
    f = F.heater(%w[2 1.8 2.1 m], "glass" => "1.2")
    g = gem_result(2, 1.8, 2.1, glass: 1.2)
    assert_equal g, f[:result]
    assert_match(/Glass and stone 1\.2 m² count as 1\.4 m³ more\./, f[:details].join(" "))
  end

  def test_square_feet_options_are_converted
    f = F.heater(%w[7 6 7 ft], glass: "12", stone: "20", log: "yes")
    g = gem_result(7 * 0.3048, 6 * 0.3048, 7 * 0.3048,
                   glass: 12 / 10.7639, masonry: 20 / 10.7639, log: true)
    assert_equal g, f[:result]
    assert f[:result][:input][:log]
    refute(f[:details].any? { |d| d.include?("Log") })
    assert(f[:notes].any? { |n| n.include?("log walls") })
  end

  def test_wood_stove_gives_volume_not_kw
    f = F.heater(%w[2.4 2 2.2 m], heater: "wood")
    assert_nil f[:result][:kw]
    assert_equal "a wood-burning stove rated for at least 10.6 m³ (373 cu ft)", f[:answer]
  end

  def test_decimal_comma_and_spaces
    assert_equal F.heater(%w[2 1.8 2.1 m])[:result], F.heater([" 2 ", "1,8", "2,1", " M "])[:result]
  end

  def test_trailing_empty_argument_is_ignored
    assert_equal F.heater(%w[6 5 7])[:result], F.heater(["6", "5", "7", ""])[:result]
  end

  def test_tall_ceiling_note_comes_from_the_gem
    f = F.heater(%w[2 2 2.5 m])
    assert(f[:notes].any? { |n| n.start_with?("A tall ceiling adds air to heat.") })
  end

  def test_errors_use_the_gem_messages
    e = assert_raises(F::Error) { F.heater(%w[30 5 7 ft]) }
    assert_match(/Check the length/, e.message)
    e = assert_raises(F::Error) { F.heater(%w[6 5 12 ft]) }
    assert_match(/Check the height/, e.message)
  end

  def test_bad_arguments
    assert_raises(F::Error) { F.heater([]) }
    assert_raises(F::Error) { F.heater(%w[6 5]) }
    assert_raises(F::Error) { F.heater(%w[6 5 7 ft 9]) }
    assert_raises(F::Error) { F.heater(%w[6 5 7 yd]) }
    assert_raises(F::Error) { F.heater(%w[six 5 7]) }
    assert_raises(F::Error) { F.heater(%w[-6 5 7]) }
    assert_raises(F::Error) { F.heater(%w[6 5 7], log: "maybe") }
    assert_raises(F::Error) { F.heater(%w[6 5 7], heater: "gas") }
    assert_raises(F::Error) { F.heater(%w[6 5 7], glass: "lots") }
  end

  def test_grid_of_rooms_matches_gem_in_meters
    count = 0
    [0.9, 1.2, 1.5, 2, 2.5, 3, 4, 6].each do |l|
      [0.9, 1.5, 2, 3].each do |w|
        [1.7, 2, 2.3, 3].each do |h|
          [0, 1, 3.5].each do |glass|
            f = F.heater([l, w, h, "m"].map(&:to_s), glass: glass.to_s)
            assert_equal gem_result(l, w, h, glass: glass), f[:result]
            count += 1
          end
        end
      end
    end
    assert_equal 384, count
  end
end
