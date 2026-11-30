#!/usr/bin/env ruby
# frozen_string_literal: true

# Checks the built site against the Riley Ramone restyle.
# Run after `bundle exec jekyll build`.

root = File.expand_path("..", __dir__)
site = File.join(root, "_site")
failures = []

def read(path)
  File.read(path)
end

def check(failures, label)
  result = yield
  failures << label unless result
rescue StandardError => e
  failures << "#{label} (#{e.message})"
end

check(failures, "site was built") { Dir.exist?(site) }

index_path = File.join(site, "index.html")
check(failures, "home page exists") { File.file?(index_path) }

if File.file?(index_path)
  index = read(index_path)
  check(failures, "theme is chosen before the stylesheet") do
    index.index("localStorage.getItem") < index.index("/assets/main.css")
  end
  check(failures, "theme follows prefers-color-scheme when unset") do
    index.include?("prefers-color-scheme: dark")
  end
  check(failures, "theme choice is stored") { index.include?('localStorage.setItem("theme"') }
  check(failures, "theme switch is a button") do
    index.include?('class="theme-switch"') &&
      index.include?('type="button"') &&
      index.include?("aria-pressed") &&
      index.include?("aria-label") &&
      index.include?('data-theme-toggle')
  end
  check(failures, "sun and moon are the theme icons") do
    index.include?('class="sun"') && index.include?('class="moon"')
  end
  check(failures, "home hero uses the cover wordmark") do
    index.include?('class="wordmark"') && index.include?("Riley") && index.include?("Ramone")
  end
  check(failures, "capsule is decorative") do
    index.include?('class="capsule"') && index.include?('aria-hidden="true"')
  end
  check(failures, "site description is the lede") do
    index.include?("pixel junkie")
  end
  check(failures, "home intro copy is unchanged") do
    index.include?("make some of the contents of my brain useful")
  end
  check(failures, "favicon is linked") do
    index.include?('rel="icon"') && index.include?("image/svg+xml") && index.include?("/assets/favicon.svg")
  end
  check(failures, "seo and feed tags remain") do
    index.include?("Jekyll SEO tag") && index.include?("feed.xml")
  end
  check(failures, "mastodon rel=me is kept") do
    index.include?('rel="me"') && index.include?("https://indieweb.social/@riley")
  end
  check(failures, "github and twitter links are present") do
    index.include?("https://github.com/rillus") && index.include?("https://twitter.com/rillus")
  end
  check(failures, "social labels are text") do
    index.include?(">GitHub<") && index.include?(">Mastodon<") && index.include?(">Twitter<")
  end
end

css_path = File.join(site, "assets", "main.css")
check(failures, "stylesheet was compiled") { File.file?(css_path) }

if File.file?(css_path)
  css = read(css_path)
  flat = css.gsub(/\s+/, "")
  palette = %w[
    #ffab40 #4c3821 #ffe7ca #df963a #2e2114 #ffecd5 #694a26
  ]
  hexes = css.scan(/#[0-9a-fA-F]{3,8}/).map(&:downcase).uniq
  unknown = hexes.reject { |hex| palette.include?(hex) }
  check(failures, "css stays inside the palette (#{unknown.join(', ')})") { unknown.empty? }
  check(failures, "self-hosted bricolage and literata") do
    css.include?("Bricolage Grotesque") &&
      css.include?("Literata") &&
      flat.include?("font-display:swap") &&
      css.include?("fonts/bricolage-grotesque-latin.woff2") &&
      css.include?("fonts/literata-latin.woff2")
  end
  check(failures, "no banned brand faces") do
    !css.match?(/Inter|Roboto|Arial|system-ui/)
  end
  check(failures, "no shadows or gradients") do
    !css.include?("box-shadow") && !css.include?("gradient")
  end
  check(failures, "focus ring is a dashed offset") do
    css.include?("dashed") && flat.include?("outline-offset:2px")
  end
  check(failures, "theme switch uses the guide size") do
    flat.include?("width:4.6rem") && flat.include?("height:2.15rem")
  end
  check(failures, "reduced motion is honoured") do
    css.include?("prefers-reduced-motion")
  end
  check(failures, "day and night tokens are both present") do
    flat.include?("--bg:#ffab40") && flat.include?("--bg:#2e2114") && flat.include?("--card-hot:#694a26")
  end
  check(failures, "code, kbd, and samp use a monospace stack") do
    css.match?(/ui-monospace,\s*"SF Mono",\s*SFMono-Regular,\s*Menlo,\s*Consolas,\s*"Liberation Mono",\s*monospace/) &&
      css.match?(/kbd\s*,/) &&
      css.match?(/samp\s*[,{]/)
  end
  check(failures, "code is about 0.9em and blocks stay at least 15px") do
    css.match?(/font-size:\s*0?\.9em/) &&
      css.match?(/max\(\s*0?\.9em,\s*15px\s*\)/)
  end
  check(failures, "pre blocks scroll inside the wash sheet") do
    css.include?("min-width: 0") &&
      css.match?(/white-space:\s*pre\s*;/) &&
      css.match?(/\.prose pre[\s\S]*?overflow-x:\s*auto/) &&
      css.match?(/\.prose \.highlight > pre[\s\S]*?overflow:\s*visible/)
  end
end

{
  "about" => File.join(site, "about", "index.html"),
  "privacy" => File.join(site, "g2-karaoke", "privacy", "index.html"),
  "missing" => File.join(site, "404.html"),
  "hooks" => File.join(site, "2025", "02", "12", "react-hooks.html"),
  "canon" => File.join(site, "canon-first-write-a-novel-with-ai", "index.html"),
  "pareto" => File.join(site, "2026", "08", "01", "practical-pareto-principle.html"),
  "software" => File.join(site, "Software.html"),
  "feed" => File.join(site, "feed.xml"),
  "favicon" => File.join(site, "assets", "favicon.svg"),
  "bricolage" => File.join(site, "assets", "fonts", "bricolage-grotesque-latin.woff2"),
  "literata" => File.join(site, "assets", "fonts", "literata-latin.woff2"),
  "cname" => File.join(site, "CNAME"),
  "vosk" => File.join(site, "g2-karaoke", "vosk-model-small-en-us-0.15.tar.gz")
}.each do |label, path|
  check(failures, "#{label} exists at #{path.sub(site, '')}") { File.exist?(path) }
end

posts_page = [File.join(site, "posts.html"), File.join(site, "posts", "index.html"), File.join(site, "posts")].find { |path| File.file?(path) }
check(failures, "posts page exists") { posts_page }

if File.file?(File.join(site, "about", "index.html"))
  about = read(File.join(site, "about", "index.html"))
  check(failures, "about copy is unchanged") do
    about.include?("Welcome to this experimental site") && about.include?("How this site was built")
  end
end

if File.file?(File.join(site, "g2-karaoke", "privacy", "index.html"))
  privacy = read(File.join(site, "g2-karaoke", "privacy", "index.html"))
  check(failures, "privacy page still explains the karaoke app") do
    privacy.include?("Karaoke Lyrics") && privacy.include?("vosk-model-small-en-us-0.15")
  end
end

if File.file?(File.join(site, "404.html"))
  missing = read(File.join(site, "404.html"))
  check(failures, "404 text is unchanged") do
    missing.include?("Page not found :(") && missing.include?("The requested page could not be found.")
  end
end

if File.file?(File.join(site, "2025", "02", "12", "react-hooks.html"))
  hooks = read(File.join(site, "2025", "02", "12", "react-hooks.html"))
  check(failures, "a post without front matter still uses the post layout") do
    hooks.include?("React Hooks") && hooks.include?("useState") && hooks.include?("theme-switch") && hooks.include?('class="kicker"')
  end
end

if File.file?(File.join(site, "feed.xml"))
  feed = read(File.join(site, "feed.xml"))
  check(failures, "feed still lists posts") { feed.include?("<entry>") && feed.include?("Pareto") }
end

if File.file?(File.join(site, "assets", "favicon.svg"))
  icon = read(File.join(site, "assets", "favicon.svg"))
  check(failures, "favicon mark matches the guide") do
    icon.include?('x="18"') && icon.include?('y="-6"') &&
      icon.include?('width="22"') && icon.include?('height="34"') &&
      icon.include?('rx="11"') && icon.include?("prefers-color-scheme: dark") &&
      icon.include?("#FFAB40") && icon.include?("#4C3821") && icon.include?("#2E2114")
  end
end

source_vosk = File.join(root, "g2-karaoke", "vosk-model-small-en-us-0.15.tar.gz")
built_vosk = File.join(site, "g2-karaoke", "vosk-model-small-en-us-0.15.tar.gz")
check(failures, "vosk model was copied unchanged") do
  File.file?(source_vosk) && File.file?(built_vosk) && File.size(source_vosk) == File.size(built_vosk)
end

if File.file?(File.join(site, "CNAME"))
  check(failures, "CNAME is still ramone.co") { read(File.join(site, "CNAME")).strip == "ramone.co" }
end

post_html = Dir.glob(File.join(site, "**", "*.html")).count { |path| read(path).include?("post h-entry") }
check(failures, "at least three posts were rendered (found #{post_html})") { post_html >= 3 }

software_html = File.join(site, "Software.html")
if File.file?(software_html)
  software = read(software_html)
  check(failures, "software list keeps its copy and gets the layout") do
    software.include?("Vroidstudio") &&
      software.include?("theme-switch") &&
      !software.include?('class="post-title"></h1>') &&
      !software.include?("post-title\"></h1>")
  end
end

check(failures, "raw Software.md stays published") do
  File.file?(File.join(site, "Software.md"))
end

if failures.empty?
  puts "ok #{post_html} posts"
  exit 0
end

warn "failed #{failures.length}:"
failures.each { |failure| warn "  - #{failure}" }
exit 1
