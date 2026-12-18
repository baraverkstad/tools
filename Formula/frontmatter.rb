class Frontmatter < Formula
  desc "Print YAML front-matter from files"
  homepage "https://github.com/baraverkstad/tools"
  url "https://github.com/baraverkstad/tools/archive/refs/tags/v1.4.tar.gz"
  sha256 "e1ae7e508cb762269e0ca158a70c537b256de6cf63ec95c7805e388659c49ea9"
  license "MIT"

  def install
    bin.install "bin/frontmatter"
    man1.install "man/frontmatter.1"
  end

  test do
    (testpath/"test.md").write <<~EOF
      ---
      title: Test
      ---
      # Heading
      content
    EOF
    assert_equal "title: Test", shell_output("#{bin}/frontmatter test.md").strip
    assert_match "Test", shell_output("#{bin}/frontmatter --titles test.md")
  end
end
