# frozen_string_literal: true

require 'rubocop'
require 'tmpdir'

# Runs RuboCop in an app that inherits this gem's .rubocop.yml, the way inherit_gem loads it.
RSpec.describe 'the config inherited by an app' do # rubocop:disable RSpec/DescribeClass
  let(:model) do
    <<~RUBY
      class Account < ApplicationRecord
        validates :email, uniqueness: true

        def live?
          Rails.env.production?
        end
      end
    RUBY
  end
  let(:service) { "class Charge\n  def call; end\nend\n" }
  let(:files) do
    {
      '.rubocop.yml' => "inherit_from: #{File.expand_path('../.rubocop.yml', __dir__)}\n",
      'db/structure.sql' => "CREATE TABLE public.accounts (\n    email character varying\n);\n",
      'app/models/account.rb' => model,
      'app/services/charge.rb' => service,
      'lib/account.rb' => model,
      'lib/charge.rb' => service
    }
  end

  let(:offenses) do
    Dir.mktmpdir do |app|
      files.each do |path, content|
        FileUtils.mkdir_p(File.dirname(File.join(app, path)))
        File.write(File.join(app, path), content)
      end
      Dir.chdir(app) { run_rubocop }
    end
  end

  def run_rubocop
    streams = [$stdout, $stderr]
    $stdout = StringIO.new
    $stderr = StringIO.new
    RuboCop::CLI.new.run(['--cache', 'false', '--format', 'emacs', '--only', 'Custom'])
    $stdout.string.scan(/\/(\w+\/\w+\/\w+\.rb):\d+:\d+: \w: (Custom\/\w+)/).uniq
  ensure
    $stdout, $stderr = streams
  end

  it 'checks the models and services of the app, and no file outside them' do
    expect(offenses).to contain_exactly(
      ['app/models/account.rb', 'Custom/UniqueValidationWithoutIndex'],
      ['app/models/account.rb', 'Custom/RailsEnvInModel'],
      ['app/services/charge.rb', 'Custom/ServiceSuperclass']
    )
  end
end
