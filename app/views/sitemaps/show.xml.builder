xml.instruct!
xml.urlset :xmlns => "http://www.sitemaps.org/schemas/sitemap/0.9" do
  @entries.each do |id, updated_at, fond_id|
    xml.url do
      xml.loc "#{public_site_url}#{fond_id ? "/fonds/#{fond_id}" : ''}/#{@section}/#{id}"
      xml.lastmod updated_at.utc.iso8601 if updated_at
    end
  end
end
