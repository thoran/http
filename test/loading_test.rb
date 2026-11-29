# test/loading_test.rb

require 'fileutils'
require 'minitest/autorun'
require 'tmpdir'

require_relative '../lib/http'

# In its own process, since this one has loaded the file directly and so could
# not tell what requiring the gem by its own name would bring.
describe 'loading' do
  def ruby(source, load_path: [])
    lib = File.expand_path('../lib', __dir__)
    includes = (load_path + [lib]).map{|directory| "-I#{directory}"}
    IO.popen(['ruby', *includes, '-e', source], err: [:child, :out]){|io| io.read}.strip
  end

  # Files of the same names as those lib/ carries, each failing if it's loaded.
  def with_decoys
    Dir.mktmpdir do |directory|
      %w{
        HTTP/METHODS.rb
        HTTP/VERSION.rb
        Thoran/Hash/XWwwFormUrlencode/x_www_form_urlencode.rb
        Thoran/String/Urlencode/urlencode.rb
      }.each do |path|
        FileUtils.mkdir_p(File.join(directory, File.dirname(path)))
        File.write(File.join(directory, path), "raise 'A decoy #{path} was loaded.'\n")
      end
      yield(directory)
    end
  end

  # The gem is http.rb, so require 'http.rb' reads lib/http.rb.  A capitalised
  # load file answers that only on a case-insensitive filesystem.  Dir.entries
  # reports the name as stored, so this asks what a case-sensitive filesystem
  # would ask.
  it "carries the lowercase file the gem's name asks for" do
    _(Dir.entries(File.expand_path('../lib', __dir__))).must_include 'http.rb'
  end

  it "defines HTTP upon requiring the gem by name" do
    _(ruby('require "http.rb"; print defined?(HTTP)')).must_equal 'constant'
  end

  it "defines the version too" do
    _(ruby('require "http.rb"; print HTTP::VERSION')).must_equal HTTP::VERSION
  end

  it "loads its own files, though others of the same names come first on the load path" do
    with_decoys do |directory|
      _(ruby('require "http.rb"; print HTTP::VERSION, " ", {a: [1, 2]}.x_www_form_urlencode', load_path: [directory])).must_equal "#{HTTP::VERSION} a=1&a=2"
    end
  end
end
