# frozen_string_literal: true

# Local stand-in for GitHub Pages' jekyll-optional-front-matter.
# Pages runs in safe mode and does not load this file; it uses the gem.
# Markdown without front matter (Software.md) still becomes a page there,
# and the raw file stays published. This generator does the same locally.
module LocalOptionalFrontMatter
  DENYLIST = %w[
    README LICENSE LICENCE COPYING CODE_OF_CONDUCT
    CONTRIBUTING ISSUE_TEMPLATE PULL_REQUEST_TEMPLATE
  ].freeze

  class Generator < Jekyll::Generator
    safe true
    priority :normal

    def generate(site)
      site.static_files.each do |file|
        next unless file.extname.casecmp(".md").zero?
        next if DENYLIST.include?(File.basename(file.name, ".*").upcase)

        site.pages << Jekyll::Page.new(
          site,
          file.instance_variable_get(:@base),
          file.instance_variable_get(:@dir),
          file.instance_variable_get(:@name)
        )
      end
    end
  end
end
