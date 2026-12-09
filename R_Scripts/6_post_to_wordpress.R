# ------------------------------------------------------------------
# Make a plain copy of the blog post to paste into WordPress.
#
# Renders the Quarto post to Markdown, strips the Quarto-specific
# wrappers, and converts it to one bare HTML page: headings,
# paragraphs, links, tables and footnotes, with no styling or
# JavaScript. Open it in a browser, select all, copy, and paste into
# the WordPress editor, which turns it into blocks.
#
# The figure can't travel in a copy-paste, so the page shows a
# placeholder where it goes; upload the PNG to WordPress and insert
# it there.
#
# INPUT   Writing/us_canada_trade_conflict.qmd
# OUTPUT  Writing/wordpress/wordpress_post.html
#         Writing/wordpress/thermostatic_house_vote.png
# ------------------------------------------------------------------

suppressMessages({
  library(stringr); library(here)
})
here::i_am("R_Scripts/6_post_to_wordpress.R")   # root = project, not R_Scripts/

OUT_DIR <- here("Writing", "wordpress")
QMD     <- here("Writing", "us_canada_trade_conflict.qmd")
FIG     <- "thermostatic_house_vote.png"

# --- 1. Render to Markdown ------------------------------------------
# gfm turns the interactive state table into a plain one (see the
# tbl-descriptives chunk) and resolves "Table 1"/"Figure 1" numbers.
# Sys.which() finds Quarto on the PATH; otherwise use RStudio's copy.
quarto_bin <- Sys.which("quarto")
if (!nzchar(quarto_bin))
  quarto_bin <- "/Applications/RStudio.app/Contents/Resources/app/quarto/bin/quarto"

dir.create(OUT_DIR, showWarnings = FALSE)
status <- system2(quarto_bin, c("render", shQuote(QMD), "--to", "gfm",
                                "--output-dir", shQuote(OUT_DIR)))
stopifnot(status == 0)
md_path <- file.path(OUT_DIR, "us_canada_trade_conflict.md")
md <- readLines(md_path, encoding = "UTF-8")

# --- 2. Strip Quarto wrappers ---------------------------------------
md <- md |>
  # "Table 1" cross-reference links point at anchors WordPress won't have
  str_replace_all('<a href="#[^"]*" class="quarto-xref">([^<]*)</a>', "\\1") |>
  # the figure: a placeholder in its place
  str_replace("^!\\[\\]\\(.*\\.png\\)$",
              sprintf("**[INSERT FIGURE HERE: upload %s]**", FIG))
md <- md[!str_detect(md, "^</?div( [^>]*)?>$")]   # layout <div>s around tables/figures

# --- 3. Bare HTML page ----------------------------------------------
writeLines(md, md_path, useBytes = TRUE)
rmarkdown::pandoc_convert(md_path, from = "gfm", to = "html",
                          output = file.path(OUT_DIR, "wordpress_post.html"),
                          options = c("--standalone", "--wrap=none",
                                      "--metadata", "pagetitle=WordPress copy"))
unlink(c(md_path, file.path(OUT_DIR, "us_canada_trade_conflict_files")),
       recursive = TRUE)

file.copy(here("Output", FIG), file.path(OUT_DIR, FIG), overwrite = TRUE)
message("Open Writing/wordpress/wordpress_post.html in a browser, select all, ",
        "copy, and paste into the WordPress editor.")
