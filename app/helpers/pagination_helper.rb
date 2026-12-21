# Rails 6.1 carica gli helper prima che will_paginate abbia caricato la sua parte ActionView
require "will_paginate/view_helpers/action_view"

# Based on https://gist.github.com/purcell/1205828

module PaginationHelper

  class BootstrapLinkRenderer < ::WillPaginate::ActionView::LinkRenderer
    protected

    def html_container(html)
      tag :nav, tag(:ul, html, :class => "pagination"), container_attributes.merge(:class => "pagination-wrapper", :'aria-label' => "Paginazione")
    end

    def page_number(page)
      if page == current_page
        tag :li, tag(:span, page, :class => "page-link", :'aria-current' => "page"), :class => "page-item active"
      else
        tag :li, link(page, page, :rel => rel_value(page), :class => "page-link", :'aria-label' => "Pagina #{page}"), :class => "page-item"
      end
    end

    def gap
      tag :li, tag(:span, '&hellip;'.html_safe, :class => "page-link"), :class => "page-item disabled", :'aria-hidden' => "true"
    end

    def previous_or_next_page(page, text, classname)
      label = classname.to_s.start_with?("prev") ? "Pagina precedente" : "Pagina successiva"
      if page
        tag :li, link(text, page, :class => "page-link", :'aria-label' => label), :class => "page-item"
      else
        tag :li, tag(:span, text, :class => "page-link", :'aria-hidden' => "true"), :class => "page-item disabled"
      end
    end
  end

  def bs_paginate(pages)
    will_paginate(pages, :class => 'pagination', :inner_window => 2, :outer_window => 0, :renderer => BootstrapLinkRenderer)
  end

end
