# frozen_string_literal: true

module RedmineSaunaMacros
  # Turns Formatter results into HTML inside a Redmine view (wiki, issues, news).
  module View
    module_function

    def heater(view, f)
      view.content_tag(:div, class: "sauna-macro sauna-heater") do
        parts = []
        parts << view.content_tag(:p, class: "sauna-heater-answer") do
          view.safe_join(["Sauna heater: ", view.content_tag(:strong, f[:answer])])
        end
        parts << view.content_tag(:p, f[:details].join(" "), class: "sauna-heater-details")
        f[:notes].each { |n| parts << view.content_tag(:p, n, class: "sauna-heater-note") }
        parts << view.content_tag(:p, view.content_tag(:em, f[:source]), class: "sauna-heater-source")
        view.safe_join(parts)
      end
    end

    def temp(view, f)
      view.content_tag(:span, f[:text], class: "sauna-macro sauna-temp", title: f[:title])
    end
  end
end
