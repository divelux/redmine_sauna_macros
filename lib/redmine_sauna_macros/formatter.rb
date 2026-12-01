# frozen_string_literal: true

require "sauna_planner"

module RedmineSaunaMacros
  # Reads macro arguments and returns plain data and text. No Rails here, so it
  # can be tested without Redmine.
  module Formatter
    class Error < ArgumentError; end

    M_PER_FT = SaunaPlanner::Heater::M_PER_FT
    YES = %w[yes y true 1 on].freeze
    NO = %w[no n false 0 off].freeze

    module_function

    # "194F", "194 F", "194°F", "194 °F", "-5.5c", "80C" -> [194.0, "F"]
    def parse_temp(text)
      s = text.to_s.strip.tr(",", ".")
      m = s.match(/\A([+-]?\d+(?:\.\d+)?)\s*(?:°|º|deg\s*)?\s*([CcFf])\z/)
      raise Error, "Write a temperature with its unit, for example 194F or 90C." unless m

      [m[1].to_f, m[2].upcase]
    end

    # JavaScript Math.round, the rounding used by the DIVELUX web tools.
    def js_round(v)
      (v + 0.5).floor
    end

    # Whole number without ".0"; other numbers as written (up to 2 decimals).
    def num_text(v)
      r = v.to_f.round(2)
      r == r.to_i ? r.to_i.to_s : r.to_s
    end

    # {{sauna_temp(194F)}}. mode "only" prints just the converted value.
    def temp(arg, mode = nil)
      value, unit = parse_temp(arg)
      if unit == "F"
        raise Error, "#{num_text(value)} °F is below absolute zero." if value < -459.67

        to_value = js_round(SaunaPlanner::Planner.f2c(value))
        to_unit = "C"
      else
        raise Error, "#{num_text(value)} °C is below absolute zero." if value < -273.15

        to_value = js_round(SaunaPlanner::Planner.c2f(value))
        to_unit = "F"
      end
      mode = mode.to_s.strip.downcase
      raise Error, "The second argument can only be \"only\"." unless ["", "only"].include?(mode)

      from = "#{num_text(value)} °#{unit}"
      to = "#{to_value} °#{to_unit}"
      {
        value: value, unit: unit, to_value: to_value, to_unit: to_unit,
        text: mode == "only" ? to : "#{from} (#{to})",
        title: "#{from} = #{to}, rounded to the nearest whole degree"
      }
    end

    def number(text, what)
      s = text.to_s.strip.tr(",", ".")
      raise Error, "Enter the #{what} as a number." unless s.match?(/\A\d+(?:\.\d+)?\z|\A\.\d+\z/)

      s.to_f
    end

    def flag(text, what)
      s = text.to_s.strip.downcase
      return false if s.empty? || NO.include?(s)
      return true if YES.include?(s)

      raise Error, "#{what} must be yes or no."
    end

    # {{sauna_heater(length, width, height, unit, glass=, stone=, log=, heater=)}}
    def heater(args, options = {})
      args = Array(args).map { |a| a.to_s.strip }
      args.pop while args.any? && args.last.empty?
      raise Error, "Give the length, width and height, for example {{sauna_heater(6, 5, 7, ft)}}." if args.size < 3
      raise Error, "Too many arguments: length, width, height and unit (ft or m)." if args.size > 4

      unit = (args[3] || "ft").downcase
      unit = { "feet" => "ft", "foot" => "ft", "'" => "ft", "meters" => "m", "metres" => "m", "meter" => "m", "metre" => "m" }.fetch(unit, unit)
      raise Error, "The unit must be ft or m." unless %w[ft m].include?(unit)

      opts = (options || {}).transform_keys(&:to_s)
      l, w, h = args[0, 3].zip(%w[length width height]).map { |a, what| number(a, what) }
      glass = opts["glass"].to_s.strip.empty? ? 0.0 : number(opts["glass"], "glass area")
      stone = opts["stone"].to_s.strip.empty? ? 0.0 : number(opts["stone"], "stone area")
      log = flag(opts["log"], "log")
      kind = opts["heater"].to_s.strip.downcase
      kind = "electric" if kind.empty?
      raise Error, "heater must be electric or wood." unless %w[electric wood].include?(kind)

      ft = unit == "ft"
      input = {
        length: ft ? l * M_PER_FT : l,
        width: ft ? w * M_PER_FT : w,
        height: ft ? h * M_PER_FT : h,
        glass: ft ? SaunaPlanner::Heater.sqft_to_m2(glass) : glass,
        masonry: ft ? SaunaPlanner::Heater.sqft_to_m2(stone) : stone,
        log: log,
        heater: kind
      }
      r = SaunaPlanner.heater(input)
      raise Error, r[:errors].values.join(" ") unless r[:ok]

      room = "#{[l, w, h].map { |v| num_text(v) }.join(' × ')} #{unit}"
      vol = ft ? "#{r[:volumeCuFt]} cu ft" : "#{num_text(r[:volumeM3])} m³"
      calc_vol = ft ? "#{r[:calcVolumeCuFt]} cu ft" : "#{num_text(r[:calcVolumeM3])} m³"
      calc_vol_other = ft ? "#{num_text(r[:calcVolumeM3])} m³" : "#{r[:calcVolumeCuFt]} cu ft"

      answer =
        if kind == "electric"
          "#{num_text(r[:kw][:low])}–#{num_text(r[:kw][:high])} kW electric heater"
        else
          "a wood-burning stove rated for at least #{calc_vol} (#{calc_vol_other})"
        end

      details = []
      details << "Room #{room}: #{vol}."
      if r[:surfaceM2].positive?
        area = ft ? "#{num_text(r[:surfaceSqFt])} sq ft" : "#{num_text(r[:surfaceM2])} m²"
        extra = ft ? "#{r[:extraCuFt]} cu ft" : "#{num_text(r[:extraM3])} m³"
        details << "Glass and stone #{area} count as #{extra} more."
      end
      details << "Volume to heat: #{calc_vol} (#{calc_vol_other})."

      {
        room: room, unit: unit, kind: kind, result: r,
        answer: answer,
        details: details,
        notes: r[:notes],
        source: "Heater makers' published sizing rules (Harvia, HUUM). " \
                "Confirm with the heater manufacturer; have an electrician check the circuit."
      }
    end
  end
end
