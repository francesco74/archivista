xml.instruct!
xml.sitemapindex :xmlns => "http://www.sitemaps.org/schemas/sitemap/0.9" do
  @pages.each do |section, page|
    xml.sitemap { xml.loc "#{public_site_url}/sitemaps/#{section}-#{page}.xml" }
  end
end
