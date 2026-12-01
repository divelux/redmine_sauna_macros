# Sauna Macros for Redmine

Two small wiki macros for teams that plan, build or run saunas in Redmine
(construction projects, spa maintenance, a club's wiki):

| Macro | Shows |
|---|---|
| `{{sauna_heater(6, 5, 7, ft)}}` | the electric heater size (kW range) or wood stove size (room volume) for the hot room |
| `{{sauna_temp(194F)}}` | a sauna temperature in both scales: **194 °F (90 °C)** |

Works in wiki pages, issues, news and anywhere else Redmine formats text,
with Textile and Markdown/CommonMark. Redmine 5.0 or later (tested on 5.1.12
and 6.1.6). MIT licence, free.

![The macros on a Redmine 6.1 wiki page](screenshots/redmine-6.1-wiki.png)

## Install

```sh
cd /path/to/redmine/plugins
git clone https://github.com/divelux/redmine_sauna_macros.git
cd ..
bundle install          # installs the sauna_planner gem
# restart Redmine
```

No database migration is needed. The plugin appears under
*Administration → Plugins* as "Sauna Macros", and both macros are listed in the
wiki help (`{{macro_list}}`).

To remove it, delete `plugins/redmine_sauna_macros` and restart Redmine.

## `{{sauna_heater(length, width, height, unit, options)}}`

Length, width and height of the hot room (inside), then `ft` (default) or `m`.

```
{{sauna_heater(6, 5, 7, ft)}}
{{sauna_heater(6, 5, 7, ft, glass=12)}}
{{sauna_heater(7, 6, 7, ft, glass=12, stone=20, log=yes)}}
{{sauna_heater(2.4, 2, 2.2, m, heater=wood)}}
```

| Option | Meaning |
|---|---|
| `glass=` | uninsulated glass area: sq ft with `ft`, m² with `m` |
| `stone=` | uninsulated stone, tile or brick area, same units |
| `log=yes` | bare log walls |
| `heater=wood` | wood-burning stove: the answer is the room volume the stove must be rated for, not kW |

The numbers come from the [sauna_planner](https://rubygems.org/gems/sauna_planner)
gem, which follows heater makers' published sizing guidance:

1. 1 kW of heater power per cubic metre of room (Harvia; HUUM says the same).
2. Each m² of glass, stone or similar surface counts as 1.2 m³ of extra volume (Harvia).
3. Bare log walls: room volume × 1.5 (Harvia).
4. Low end of the kW range: 1 kW per 50 cu ft (the retail shortcut that matches Harvia's worked example).

The tool covers rooms from 3 ft to 19 ft 8 in (0.9 to 6 m) a side and ceilings
from 5 ft 7 in to 9 ft 10 in (1.7 to 3 m). Anything outside that, or a typo,
shows Redmine's usual red "Error executing the macro" box with the reason.

A macro cannot see your room. Always confirm the size with the heater
manufacturer and have a licensed electrician check the circuit.

## `{{sauna_temp(value+unit)}}`

```
{{sauna_temp(194F)}}        -> 194 °F (90 °C)
{{sauna_temp(80C)}}         -> 80 °C (176 °F)
{{sauna_temp(80C, only)}}   -> 176 °F
```

`194F`, `194 F`, `194°F` and `79,5C` are all understood. The result is rounded
to the nearest whole degree; hovering shows the full conversion.

## Tests

Inside a Redmine checkout (renders the macros through Redmine's own formatter):

```sh
bin/rails redmine:plugins:test NAME=redmine_sauna_macros
```

On their own, without Redmine (only the argument parsing and the numbers):

```sh
gem install sauna_planner minitest rake
rake test
```

The tests compare every result with the sauna_planner gem: 384 rooms in metres,
rooms in feet with glass, stone and log walls, and every whole-degree sauna
temperature from 100 to 230 °F and 40 to 110 °C.

## About

Made by DIVELUX, makers of wool sauna hats in Irvine, California. The same
heater method runs in the free online sauna tools at
https://diveluxsaunahat.com/pages/sauna-tools.

The code, tests and this README were written with the help of an AI coding
assistant (Claude, by Anthropic) and checked by running the tests above in
Redmine 5.1 and 6.1 (official Docker images, SQLite).

Licence: MIT, see [LICENSE.txt](LICENSE.txt).
