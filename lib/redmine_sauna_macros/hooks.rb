# frozen_string_literal: true

module RedmineSaunaMacros
  # Adds the small stylesheet for the macro boxes to every page.
  class Hooks < Redmine::Hook::ViewListener
    def view_layouts_base_html_head(_context = {})
      stylesheet_link_tag("sauna_macros", plugin: "redmine_sauna_macros")
    end
  end
end
