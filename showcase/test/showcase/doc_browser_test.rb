# frozen_string_literal: true

require "json"
require "uri"

require_relative "../test_helper"
require_relative "browser"

module Sumi
  module Showcase
    class DocBrowserTest < Minitest::Test
      ROOT = File.expand_path("../..", __dir__)
      VIEWPORT = [375, 667].freeze

      def setup
        skip("set BROWSER=1 to run browser checks") unless ENV["BROWSER"] == "1"

        @browser = Browser.new(root: File.join(ROOT, "doc"))
        @browser.start
      rescue Browser::Unavailable => e
        browser_unavailable(e)
      end

      def teardown
        @browser&.stop
      rescue Browser::Unavailable => e
        browser_unavailable(e)
      rescue Browser::Error => e
        flunk(e.message)
      end

      def test_dsl_metadata_labels_are_unique
        cli("goto", "http://127.0.0.1:#{@browser.port}/dsl/")
        duplicates = eval_json(
          <<~JS
            () => Array.from(document.querySelectorAll('.dsl-entry')).filter((entry) => {
              const labels = Array.from(entry.querySelectorAll('.dsl-meta > *'), (label) =>
                label.textContent.trim().toLowerCase()
              );
              return new Set(labels).size !== labels.length;
            }).map((entry) => entry.querySelector('.dsl-word').textContent.trim())
          JS
        )

        assert_empty(duplicates)
      end

      def test_code_blocks_preserve_source_and_highlighting
        cli("resize", "1440", "1000")
        cli("goto", "http://127.0.0.1:#{@browser.port}/start/")
        %w[light dark].each do |theme|
          cli("eval", "() => localStorage.setItem('theme', '#{theme}')")
          cli("reload")
          blocks = eval_json(
            <<~JS
              () => Array.from(document.querySelectorAll('.content pre code')).map((code) => ({
                language: code.dataset.lang,
                colors: new Set(Array.from(code.querySelectorAll('span'), (span) =>
                  getComputedStyle(span).color
                )).size,
                markup: code.querySelectorAll('svg, a, pre').length
              }))
            JS
          )
          blocks.each do |block|
            label = "start #{theme} #{block.fetch("language", "plain")}"
            assert_equal(0, block.fetch("markup"), label)
            next unless %w[ruby xml bash sh].include?(block["language"])

            assert_operator(block.fetch("colors"), :>, 1, label)
          end
        end

        cli("goto", "http://127.0.0.1:#{@browser.port}/examples/")
        sources = eval_json(
          <<~JS
            () => Array.from(document.querySelectorAll('.tabs .code-panel')).flatMap((panel) =>
              ['light', 'dark'].map((theme) => ({
                name: panel.closest('.tabs').dataset.example,
                theme,
                extension: panel.classList.contains('ruby-panel') ? 'sumi' : 'svg',
                source: panel.querySelector('.theme-' + theme + ' pre code')?.textContent
              }))
            )
          JS
        )
        assert_operator(sources.size, :>=, 72)
        pokey = sources.find { |source| source.values_at("name", "theme", "extension") == %w[pokey light sumi] }
        assert_equal(
          <<~RUBY
            SVG width: 100, height: 101 do
              path fill: "purple", d: %w[
                M10 101 V50 A40 40 0 0 1 90 50 V101
                L76 85 L63 101 L50 85 L37 101 L24 85 Z
              ]

              [25, 50].each { |x| circle cx: x, cy: 40, r: 8, fill: "white" }
            end.Save
          RUBY
            .rstrip,
          pokey.fetch("source").rstrip
        )
        sources.each do |source|
          path = "doc/data/examples/#{source.fetch("theme")}/#{source.fetch("name")}.#{source.fetch("extension")}"
          expected = File.read(File.join(ROOT, path))
          if source.fetch("extension") == "sumi"
            expected = expected.delete_prefix("#!/usr/bin/env -S ruby -S sumi\n# frozen_string_literal: true\n").lstrip
          end

          assert_equal(expected.rstrip, source.fetch("source").to_s.rstrip, path)
        end
      end

      def test_dsl_task_links_and_examples_render_as_html
        cli("resize", *VIEWPORT.map(&:to_s))
        cli("goto", "http://127.0.0.1:#{@browser.port}/dsl/#theme-script-tools")
        state = eval_json(
          <<~JS
            () => ({
              links: Array.from(document.querySelectorAll('.dsl-links a')).every((link) =>
                link.querySelector('code') && document.getElementById(link.hash.slice(1))
              ),
              count: document.querySelectorAll('.dsl-links a').length,
              entries: Array.from(document.querySelectorAll('.dsl-entry')).every((entry) =>
                entry.querySelector('.dsl-meta > span') && entry.querySelector('pre code[data-lang="ruby"]')
              ),
              inlineCode: Array.from(document.querySelectorAll('.dsl-theme-intro p, .dsl-entry > p'))
                .filter((text) => text.textContent.includes('.sumi'))
                .map((text) => Boolean(text.querySelector('code'))),
              raw: document.querySelectorAll('.dsl-themes pre, .dsl-entry pre code[data-lang="plain"]').length,
              rawMarkdown: Array.from(document.querySelectorAll('.dsl-theme-intro p, .dsl-entry > p')).filter((text) =>
                text.textContent.includes('`')
              ).length,
              themeVisible: document.querySelector('#theme-script-tools').getBoundingClientRect().top >=
                document.querySelector('header').getBoundingClientRect().bottom,
              trailing: Array.from(document.querySelectorAll('.dsl-entry pre code')).filter((code) => {
                const line = code.lastElementChild;
                return line && !line.textContent && getComputedStyle(line).display !== 'none';
              }).length
            })
          JS
        )
        assert_operator(state.fetch("count"), :>, 0)
        assert(state.fetch("links"))
        assert(state.fetch("entries"))
        assert_operator(state.fetch("inlineCode").size, :>, 0)
        assert(state.fetch("inlineCode").all?)
        assert_equal(0, state.fetch("raw"))
        assert_equal(0, state.fetch("rawMarkdown"))
        assert(state.fetch("themeVisible"))
        assert_equal(0, state.fetch("trailing"))
      end

      def test_mobile_menu_keeps_focus_and_searches_documentation
        cli("resize", *VIEWPORT.map(&:to_s))
        cli("goto", "http://127.0.0.1:#{@browser.port}/start/")
        cli("click", ".mobile-menu-toggle")
        assert_equal("search-input", eval_json("() => document.activeElement.id"))
        cli("press", "Shift+Tab")
        cli("press", "Shift+Tab")
        assert_equal(true, eval_json("() => !!document.activeElement.closest('#mobile-menu')"))
        cli("press", "Tab")
        assert_equal("mobile-menu-toggle", eval_json("() => document.activeElement.className"))
        cli("press", "Tab")
        cli("type", "IncludeChildren")
        cli("press", "ArrowDown")
        href = eval_json("() => document.activeElement.href")
        active_id = eval_json("() => document.activeElement.id")
        assert_equal(
          active_id,
          eval_json("() => document.getElementById('search-input').getAttribute('aria-activedescendant')")
        )
        assert_equal("true", eval_json("() => document.activeElement.getAttribute('aria-selected')"))
        assert_includes(["/derender/", "/compose/", "/dsl/"], URI(href).path)
        cli("press", "Escape")
        assert_equal("mobile-menu-toggle", eval_json("() => document.activeElement.className"))
        assert_equal(false, eval_json("() => document.querySelector('main').inert"))

        cli("click", ".mobile-menu-toggle")
        cli("fill", "#search-input", "IncludeChildren")
        cli("press", "ArrowDown")
        href = eval_json("() => document.activeElement.href")
        cli("press", "Enter")
        assert_equal(href, eval_json("() => location.href"))

        cli("click", ".mobile-menu-toggle")
        cli("resize", "1280", "800")
        assert_equal(
          "false",
          eval_json("() => document.querySelector('.mobile-menu-toggle').getAttribute('aria-expanded')")
        )
        assert_equal(true, eval_json("() => !!document.querySelector('header #search-input')"))
      end

      def test_example_index_toggles_and_links_to_every_card
        state = eval_json(
          <<~JS
            () => ({
              open: document.querySelector('.example-index').open,
              links: Array.from(document.querySelectorAll('.example-index a'), (link) => link.hash.slice(1)),
              cards: Array.from(document.querySelectorAll('.showcase-flow > .tabs'), (card) => card.id)
            })
          JS
        )
        refute(state.fetch("open"))
        assert_equal(state.fetch("cards"), state.fetch("links"))
        cli("eval", "() => document.querySelector('.example-index > summary').focus()")
        cli("press", "Enter")
        assert(eval_json("() => document.querySelector('.example-index').open"))
        cli("press", "Enter")
        refute(eval_json("() => document.querySelector('.example-index').open"))

        cli("hover", ".tabs[data-example='pokey'] .tabs-title-link")
        title_hover = eval_json(
          <<~JS
            () => {
              const link = document.querySelector(".tabs[data-example='pokey'] .tabs-title-link");
              return {
                textDecoration: getComputedStyle(link).textDecorationLine,
                afterContent: getComputedStyle(link, "::after").content
              };
            }
          JS
        )
        assert_equal("none", title_hover.fetch("textDecoration"))
        assert_equal("none", title_hover.fetch("afterContent"))
      end

      def test_mermaid_diagrams_are_inline
        %w[derender documents].each do |page|
          cli("goto", "http://127.0.0.1:#{@browser.port}/#{page}/")
          state = eval_json(
            <<~JS
              () => {
                const diagram = document.querySelector('.diagram');
                const svg = diagram && diagram.querySelector('svg');
                return {
                  diagrams: document.querySelectorAll('.diagram').length,
                  rendered: document.querySelectorAll('.diagram svg').length,
                  width: svg ? svg.getBoundingClientRect().width : 0,
                  scripts: document.querySelectorAll('script[src*="mermaid"]').length,
                  foreignObjects: document.querySelectorAll('.diagram foreignObject').length,
                  syntaxErrors: Array.from(document.querySelectorAll('.diagram text')).filter((node) =>
                    node.textContent.includes('Syntax error')
                  ).length
                };
              }
            JS
          )

          assert_equal(1, state.fetch("diagrams"), page)
          assert_equal(1, state.fetch("rendered"), page)
          assert_operator(state.fetch("width"), :>, 0, page)
          assert_equal(0, state.fetch("scripts"), page)
          assert_equal(0, state.fetch("foreignObjects"), page)
          assert_equal(0, state.fetch("syntaxErrors"), page)
        end
      end

      def test_tabs_support_keyboard_navigation_and_reload
        cli("resize", *VIEWPORT.map(&:to_s))
        assert_tab_state("meter", %w[true false false], [false, true, true], nil)

        cli(
          "eval",
          "() => document.querySelector('.tabs[data-example=\"meter\"] [role=tab]').focus()"
        )
        cli("press", "ArrowRight")
        assert_tab_state("meter", %w[false true false], [true, false, true], "tab-meter-ruby")

        cli("press", "End")
        assert_tab_state("meter", %w[false false true], [true, true, false], "tab-meter-xml")

        cli("press", "Home")
        assert_tab_state("meter", %w[true false false], [false, true, true], "tab-meter-svg")

        cli("reload")
        assert_tab_state("meter", %w[true false false], [false, true, true], nil)
      end

      def test_mobile_svg_previews_fit_visible_artwork
        cli("resize", *VIEWPORT.map(&:to_s))
        fixtures = eval_json(
          <<~JS
            () => {
              // Painted bounds in the source drawings, including strokes.
              const artwork = {
                meter: [1.5, 1.5, 125, 27],
                ruler: [-0.075, -0.15, 150.15, 20.3],
                checkers: [0, 0, 900, 900],
                snowflake: [-79.25, -90, 158.5, 180],
                tulips: [2.465, 2.465, 21.07, 21.07]
              };
              return Object.entries(artwork).map(([name, [x, y, width, height]]) => {
                const panel = document.querySelector('.tabs[data-example="' + name + '"] .svg-panel');
                const preview = Array.from(panel.querySelectorAll('.svg-preview')).find(
                  (node) => getComputedStyle(node).display !== 'none'
                );
                const svg = preview.shadowRoot.querySelector('svg');
                const {a, d, e, f} = svg.getScreenCTM();
                const box = panel.getBoundingClientRect();
                const left = e + a * x - box.left;
                const top = f + d * y - box.top;

                return {
                  name,
                  width: box.width,
                  height: box.height,
                  left,
                  right: box.width - left - a * width,
                  top,
                  bottom: box.height - top - d * height,
                  scaleX: a,
                  scaleY: d
                };
              });
            }
          JS
        )

        fixtures.each do |fixture|
          name = fixture.fetch("name")
          width, height, left, right, top, bottom, scale_x, scale_y = fixture.values_at(
            "width",
            "height",
            "left",
            "right",
            "top",
            "bottom",
            "scaleX",
            "scaleY"
          )
          assert_operator(scale_x, :>, 0, name)
          assert_in_delta(scale_x, scale_y, 0.001, name)
          assert_in_delta(left, right, 1, name)
          assert_in_delta(top, bottom, 1, name)
          assert_operator([left, right].min, :>=, (width * 0.15) - 1, name)

          if %w[meter ruler].include?(name)
            assert_in_delta(width * 0.15, left, 1, name)
          else
            assert_operator([top, bottom].min, :>=, (height * 0.15) - 1, name)
            assert_in_delta(0.15, [left / width, top / height].min, 0.005, name)
          end
        end
      end

      def test_mobile_showcase_cards_fit_content
        [375, 320].each do |width|
          cli("resize", width.to_s, VIEWPORT.fetch(1).to_s)
          fixtures = eval_json(
            <<~JS
              () => Array.from(document.querySelectorAll('.showcase-flow > .tabs')).map((card) => {
                const title = card.querySelector('.tabs-title-link');
                const labels = Array.from(card.querySelectorAll('[role="tab"]'));
                const panel = card.querySelector('.svg-panel');
                return {
                  name: card.dataset.example,
                  card: card.getBoundingClientRect().toJSON(),
                  panel: panel.getBoundingClientRect().toJSON(),
                  labelTops: labels.map((label) => Math.round(label.getBoundingClientRect().top)),
                  labelWidths: labels.map((label) => label.getBoundingClientRect().width),
                  titleFits: title.scrollWidth <= title.clientWidth
                };
              })
            JS
          )

          assert_operator(fixtures.size, :>=, 18)
          fixtures.each do |fixture|
            name = "#{width}px #{fixture.fetch("name")}"
            card = fixture.fetch("card")
            panel = fixture.fetch("panel")
            assert_operator(card.fetch("height"), :<=, 305, name)
            assert_equal(1, fixture.fetch("labelTops").uniq.length, name)
            assert(fixture.fetch("labelWidths").all? { it >= 44 }, name)
            assert(fixture.fetch("titleFits"), name)
            assert_operator(panel.fetch("bottom"), :<=, card.fetch("bottom") + 1, name)
          end
        end
      end

      def test_mobile_showcase_code_scrolls_without_widening_cards
        cli("resize", *VIEWPORT.map(&:to_s))
        cli("goto", "http://127.0.0.1:#{@browser.port}/examples/")

        %w[ruby xml].each do |tab|
          cli("click", ".tabs[data-example='pokey'] [data-panel-tab='#{tab}']")
          state = eval_json(
            <<~JS
              () => {
                const flow = document.querySelector('.showcase-flow');
                const card = flow.querySelector('[data-example="pokey"]');
                const panel = card.querySelector('.panel:not([hidden]) pre');
                panel.scrollLeft = 1;
                return {
                  flowWidth: flow.clientWidth,
                  cardWidth: card.getBoundingClientRect().width,
                  nextCardWidth: card.nextElementSibling.getBoundingClientRect().width,
                  codeScroll: panel.scrollLeft
                };
              }
            JS
          )

          assert_in_delta(state.fetch("flowWidth"), state.fetch("cardWidth"), 1, tab)
          assert_in_delta(state.fetch("flowWidth"), state.fetch("nextCardWidth"), 1, tab)
          assert_equal(1, state.fetch("codeScroll"), tab)
        end
      end

      def test_theme_switch_shows_themed_shadow_previews
        expected = {
          "pokey" => {"viewBox" => "10 10 80 91", "light" => "rgb(128, 0, 128)", "dark" => "rgb(229, 195, 156)"},
          "pacman" => {"viewBox" => "30 5 122 80", "light" => "rgb(128, 0, 128)", "dark" => "rgb(229, 195, 156)"},
          "orb" => {"viewBox" => "32 7 86 86", "light" => "url(\"#orb\")", "dark" => "url(\"#orb\")"},
          "heart" => {"viewBox" => "-10 -10 130 130", "light" => "rgb(128, 0, 128)", "dark" => "rgb(229, 195, 156)"}
        }

        cli("resize", "1440", "1000")
        %w[light dark].each do |theme|
          other = theme == "light" ? "dark" : "light"
          cli("goto", "http://127.0.0.1:#{@browser.port}/")
          cli("eval", "() => localStorage.setItem('theme', '#{theme}')")
          cli("reload")

          hero = eval_json(
            <<~JS
              () => {
                const container = document.querySelector('.hero-example');
                const active = container.querySelector('.hero-overlay.theme-#{theme}');
                const inactive = container.querySelector('.hero-overlay.theme-#{other}');
                const svg = active.shadowRoot.querySelector('svg');
                const pacman = svg.querySelector('#head');
                const code = svg.querySelector('g[font-family]');
                return {
                  activeDisplay: getComputedStyle(active).display,
                  inactiveDisplay: getComputedStyle(inactive).display,
                  background: getComputedStyle(container).backgroundColor,
                  pacmanFill: pacman && getComputedStyle(pacman).fill,
                  codeFill: code && getComputedStyle(code).fill
                };
              }
            JS
          )
          hero_fill = theme == "light" ? "rgb(128, 0, 128)" : "rgb(229, 195, 156)"
          hero_bg = theme == "light" ? "rgb(255, 255, 255)" : "rgb(34, 34, 34)"
          hero_ink = theme == "light" ? "rgb(36, 41, 46)" : "rgb(229, 229, 229)"
          assert_equal("block", hero.fetch("activeDisplay"), "hero #{theme}")
          assert_equal("none", hero.fetch("inactiveDisplay"), "hero #{theme}")
          assert_equal(hero_bg, hero.fetch("background"), "hero #{theme}")
          assert_equal(hero_fill, hero.fetch("pacmanFill"), "hero #{theme}")
          assert_equal(hero_ink, hero.fetch("codeFill"), "hero #{theme}")

          cli("goto", "http://127.0.0.1:#{@browser.port}/examples/")
          cli("eval", "() => localStorage.setItem('theme', '#{theme}')")
          cli("reload")

          cards = eval_json(
            <<~JS
              () => #{JSON.generate(expected.keys)}.map((name) => {
                const panel = document.querySelector('.tabs[data-example="' + name + '"] .svg-panel');
                const active = panel.querySelector('.svg-preview.theme-#{theme}');
                const inactive = panel.querySelector('.svg-preview.theme-#{other}');
                const svg = active.shadowRoot.querySelector('svg');
                const paint = svg.querySelector(':scope > path, :scope > circle');
                return {
                  name,
                  activeDisplay: getComputedStyle(active).display,
                  inactiveDisplay: getComputedStyle(inactive).display,
                  viewBox: svg.getAttribute('viewBox'),
                  fill: paint && getComputedStyle(paint).fill,
                  svgWidth: svg.getBoundingClientRect().width,
                  panelWidth: panel.getBoundingClientRect().width
                };
              })
            JS
          )

          cards.each do |card|
            name = card.fetch("name")
            label = "#{theme} #{name}"
            assert_equal("flex", card.fetch("activeDisplay"), label)
            assert_equal("none", card.fetch("inactiveDisplay"), label)
            assert_equal(expected.fetch(name).fetch("viewBox"), card.fetch("viewBox"), label)
            assert_equal(expected.fetch(name).fetch(theme), card.fetch("fill"), label)
            assert_operator(card.fetch("svgWidth"), :>=, card.fetch("panelWidth") * 0.5, label)
          end
        end
      end

      def test_homepage_overlay_scrolls_on_narrow_screens
        cli("resize", "1440", "1000")
        cli("goto", "http://127.0.0.1:#{@browser.port}/")

        desktop = overlay_widths
        assert_operator(desktop.fetch("image"), :>, 0)
        assert_equal(desktop.fetch("image"), desktop.fetch("card"))
        assert_equal(0, desktop.fetch("scroll"))

        cli("resize", *VIEWPORT.map(&:to_s))
        mobile = overlay_widths
        assert_equal(desktop.fetch("image"), mobile.fetch("image"))
        assert_operator(mobile.fetch("image"), :>, mobile.fetch("card"))
        assert_operator(mobile.fetch("page"), :<=, mobile.fetch("viewport"))
        assert_equal(1, mobile.fetch("scroll"))
        assert_operator(mobile.fetch("logoWidth"), :>=, 44)
        assert_operator(mobile.fetch("logoHeight"), :>=, 44)

        cli("resize", "320", "568")
        cli("goto", "http://127.0.0.1:#{@browser.port}/output/")
        output_overflow = eval_json(
          <<~JS
            () => ({
              scrollWidth: document.documentElement.scrollWidth,
              clientWidth: document.documentElement.clientWidth
            })
          JS
        )
        assert_operator(output_overflow.fetch("scrollWidth"), :<=, output_overflow.fetch("clientWidth"))
      end

      def test_homepage_overlay_animates_and_toggles_pause_on_click
        cli("resize", "1440", "1000")
        cli("goto", "http://127.0.0.1:#{@browser.port}/")

        initial = hero_animation_state
        assert_equal("false", initial.fetch("pressed"))
        refute(initial.fetch("paused"))
        assert_equal("running", initial.fetch("artworkPlayState"))
        assert_equal("running", initial.fetch("sourcePlayState"))
        assert_equal("hero-artwork-emphasis", initial.fetch("artworkName"))
        assert_equal("hero-source-emphasis", initial.fetch("sourceName"))
        assert_in_delta(0.55, initial.fetch("artworkOpacity"), 0.4)
        assert_in_delta(0.65, initial.fetch("sourceOpacity"), 0.4)

        sleep(0.8)
        progressed = hero_animation_state
        assert_operator(progressed.fetch("artworkOpacity"), :>, 0.2)
        assert_operator(progressed.fetch("sourceOpacity"), :>, 0.2)
        refute_equal(initial.fetch("artworkOpacity"), progressed.fetch("artworkOpacity"))

        cli("eval", "() => document.querySelector('.hero-example').click()")
        paused = hero_animation_state
        assert_equal("true", paused.fetch("pressed"))
        assert(paused.fetch("paused"))
        assert_equal("paused", paused.fetch("artworkPlayState"))
        assert_equal("paused", paused.fetch("sourcePlayState"))

        sleep(0.6)
        frozen = hero_animation_state
        assert_in_delta(paused.fetch("artworkOpacity"), frozen.fetch("artworkOpacity"), 0.001)
        assert_in_delta(paused.fetch("sourceOpacity"), frozen.fetch("sourceOpacity"), 0.001)

        cli("eval", "() => document.querySelector('.hero-example').click()")
        resumed = hero_animation_state
        assert_equal("false", resumed.fetch("pressed"))
        refute(resumed.fetch("paused"))
        assert_equal("running", resumed.fetch("artworkPlayState"))
        assert_equal("running", resumed.fetch("sourcePlayState"))

        cli("eval", "() => document.querySelector('.hero-example').focus()")
        cli("press", "Space")
        key_paused = hero_animation_state
        assert_equal("true", key_paused.fetch("pressed"))
        assert_equal("paused", key_paused.fetch("artworkPlayState"))

        cli("eval", "() => document.querySelector('.hero-example').click()")
        sleep(0.8)
        cli("dblclick", ".hero-example")
        reset = hero_animation_state
        assert_equal("true", reset.fetch("pressed"))
        assert(reset.fetch("paused"))
        assert_equal("paused", reset.fetch("artworkPlayState"))
        assert_equal("paused", reset.fetch("sourcePlayState"))
        assert_in_delta(0.38, reset.fetch("artworkOpacity"), 0.02)
        assert_in_delta(0.96, reset.fetch("sourceOpacity"), 0.02)

        sleep(0.5)
        still_reset = hero_animation_state
        assert_in_delta(0.38, still_reset.fetch("artworkOpacity"), 0.02)
        assert_in_delta(0.96, still_reset.fetch("sourceOpacity"), 0.02)

        cli("click", ".hero-example")
        restarted = hero_animation_state
        assert_equal("false", restarted.fetch("pressed"))
        refute(restarted.fetch("paused"))
        assert_equal("running", restarted.fetch("artworkPlayState"))
        assert_equal("running", restarted.fetch("sourcePlayState"))

        sleep(0.8)
        after_restart = hero_animation_state
        assert_operator(after_restart.fetch("artworkOpacity"), :>, 0.2)
        assert_operator(after_restart.fetch("sourceOpacity"), :>, 0.2)
        refute_in_delta(0.38, after_restart.fetch("artworkOpacity"), 0.005)
      end

      private

      def hero_animation_state
        eval_json(
          <<~JS
            () => {
              const card = document.querySelector('.hero-example');
              const active = Array.from(card.querySelectorAll('.hero-overlay')).find(
                (node) => getComputedStyle(node).display !== 'none'
              );
              const svg = active.shadowRoot.querySelector('svg');
              const artworkStyle = getComputedStyle(svg.querySelector('#overlay-artwork'));
              const sourceStyle = getComputedStyle(svg.querySelector('#overlay-source'));
              return {
                paused: card.hasAttribute('data-paused'),
                pressed: card.getAttribute('aria-pressed'),
                artworkPlayState: artworkStyle.animationPlayState,
                sourcePlayState: sourceStyle.animationPlayState,
                artworkName: artworkStyle.animationName,
                sourceName: sourceStyle.animationName,
                artworkOpacity: parseFloat(artworkStyle.opacity),
                sourceOpacity: parseFloat(sourceStyle.opacity)
              };
            }
          JS
        )
      end

      def overlay_widths
        eval_json(
          <<~JS
            () => {
              const card = document.querySelector('.hero-example');
              const active = Array.from(card.querySelectorAll('.hero-overlay')).find(
                (node) => getComputedStyle(node).display !== 'none'
              );
              const svg = active.shadowRoot.querySelector('svg');
              const logo = document.querySelector('header .logo-link').getBoundingClientRect();
              card.scrollLeft = 1;
              return {
                image: Math.round(svg.getBoundingClientRect().width),
                card: card.clientWidth,
                page: document.documentElement.scrollWidth,
                viewport: document.documentElement.clientWidth,
                scroll: card.scrollLeft,
                logoWidth: Math.round(logo.width),
                logoHeight: Math.round(logo.height)
              };
            }
          JS
        )
      end

      def assert_tab_state(name, selected, hidden, focused)
        state = eval_json(
          <<~JS
            () => {
              const tab = document.querySelector('.tabs[data-example="#{name}"]');
              return {
                selected: Array.from(tab.querySelectorAll('[role=tab]')).map((node) => node.getAttribute('aria-selected')),
                hidden: Array.from(tab.querySelectorAll('[role=tabpanel]')).map((node) => node.hidden),
                focused: document.activeElement && document.activeElement.id
              };
            }
          JS
        )
        assert_equal(selected, state.fetch("selected"), name)
        assert_equal(hidden, state.fetch("hidden"), name)
        assert_equal(focused, state.fetch("focused"), name) unless focused.nil?
      end

      def cli(*args)
        @browser.command(*args)
      rescue Browser::Unavailable => e
        browser_unavailable(e)
      rescue Browser::Error => e
        flunk(e.message)
      end

      def browser_unavailable(error)
        message = "browser prerequisites unavailable: #{error.message}"
        ENV.fetch("CI", nil) == "true" ? flunk(message) : skip(message)
      end

      def eval_json(source)
        output = cli("eval", source)
        payload = output.split("### Result\n", 2).fetch(1).split("\n### Ran", 2).first
        JSON.parse(payload)
      end

    end
  end
end
