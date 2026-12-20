# frozen_string_literal: true

RSpec.describe Pronto::Undercover do
  it 'has a version number' do
    expect(Pronto::UndercoverVersion::VERSION).not_to be nil
  end

  describe '#run' do
    let(:patches) { [] } # pronto-undercover uses own git wrapper for now
    let(:valid_config) do
      {
        'simplecov' => 'coverage/fixtures_coverage.json',
        'path' => '.',
        'ruby-syntax' => 'ruby34',
        'include-files' => '*.rb,Rakefile',
        'exclude-files' => 'db/*',
        'max-warnings' => 100
      }
    end
    subject { Pronto::Undercover.new(patches) }

    it 'returns no messages by default' do
      expect(subject.run).to be_empty
    end

    context 'with changes' do
      let(:test_repo_path) { File.expand_path('../fixtures', __dir__) }

      # pronto-undercover only runs in current workdir for now
      before { Dir.chdir(test_repo_path) }
      after { Dir.chdir(__dir__) }
      # runs first, in the fixtures directory, so a failed example leaves no config behind
      after { FileUtils.rm_f('.pronto.yml') }

      it 'reports undercover warnings as messages with' do
        write_config(valid_config)
        results = Pronto.run(:staged, 'test.git', nil)

        expect(results.size).to eq(3)
      end

      it 'reports severity, text, filename and line number' do
        write_config(valid_config)
        results = Pronto.run(:staged, 'test.git', nil)

        msg = results.find { |r| r.msg =~ /instance method foo/ }
        expect(msg).to be_a(Pronto::Message)
        expect(msg.line).to be_a(Pronto::Git::Line)
        expect(msg.msg).to eq(
          'instance method foo missing tests for line 10 (coverage: 0.5)'
        )
        expect(msg.level).to eq(:warning)
        expect(msg.line.new_lineno).to eq(10)
        expect(msg.runner).to eq(Pronto::Undercover)
      end

      it 'passes options from .pronto.yml to Undercover::Report' do
        write_config(valid_config)

        expect(Undercover::Report)
          .to receive(:new).and_wrap_original do |m, changeset, opts, coverage_adapter|
          expect(opts.simplecov_resultset).to eq('coverage/fixtures_coverage.json')
          expect(opts.path).to eq('.')
          expect(opts.syntax_version).to eq('ruby34')
          expect(opts.glob_allow_filters).to eq(['*.rb', 'Rakefile'])
          expect(opts.glob_reject_filters).to eq(['db/*'])
          expect(opts.max_warnings_limit).to eq(100)
          m.call(changeset, opts, coverage_adapter)
        end

        Pronto.run(:staged, 'test.git', nil)

        delete_config
      end

      it 'prints a warning message with no available coverage file' do
        write_config('simplecov' => 'does_not_exist')

        errmsg = 'Could not open file! No such file or ' \
                 "directory @ rb_sysopen - does_not_exist\n"
        expect { Pronto.run(:staged, 'test.git', nil) }
          .to output(errmsg).to_stderr

        delete_config
      end

      it 'correctly reports on a patch inside of a changed file' do
        write_config(valid_config)

        results = Pronto.run(:unstaged, 'test.git', nil)

        msg = results.find { |res| res.path == 'patch.rb' }
        expect(msg).to be_a(Pronto::Message)
        expect(msg.line).to be_a(Pronto::Git::Line)
        expect(msg.msg).to eq(
          'instance method foo_child missing tests for line 15 (coverage: 0.0)'
        )
        expect(msg.level).to eq(:warning)
        expect(msg.line.new_lineno).to eq(15)
        expect(msg.line.position).to eq(5)

        delete_config
      end

      context 'with a JSON report' do
        it 'reads coverage with the SimpleCov result adapter' do
          write_config(valid_config)

          expect_any_instance_of(
            Undercover::SimplecovResultAdapter
          ).to receive(:coverage).at_least(:once).and_call_original

          results = Pronto.run(:unstaged, 'test.git', nil)

          msg = results.find { |res| res.path == 'patch.rb' }
          expect(msg).to be_a(Pronto::Message)
          expect(msg.line).to be_a(Pronto::Git::Line)
          expect(msg.msg).to eq(
            'instance method foo_child missing tests for line 15 (coverage: 0.0)'
          )
          expect(msg.level).to eq(:warning)
          expect(msg.line.new_lineno).to eq(15)
          expect(msg.line.position).to eq(5)

          delete_config
        end
      end

      it 'warns and reports nothing when the lcov option is set' do
        write_config('lcov' => 'coverage/lcov/fixtures.lcov')

        expect(Undercover::Report).not_to receive(:new)
        expect { expect(Pronto.run(:staged, 'test.git', nil)).to be_empty }
          .to output(/LCOV reports are no longer supported. Replace the lcov option/).to_stderr

        delete_config
      end

      it 'warns and reports nothing without a coverage report' do
        # no config, and the fixtures have no coverage/coverage.json
        expect(Undercover::Report).not_to receive(:new)
        expect { expect(Pronto.run(:staged, 'test.git', nil)).to be_empty }
          .to output(/no coverage report found at coverage\/coverage.json/).to_stderr
      end

      it 'accepts include-files and exclude-files options' do
        config = valid_config.merge(
          'include-files' => '*.rb',
          'exclude-files' => 'module.rb'
        )
        write_config(config)

        results = Pronto.run(:unstaged, 'test.git', nil)

        matched_files = results.map { _1.path }
        expect(matched_files).to include('patch.rb')
        expect(matched_files).not_to include('module.rb')

        delete_config
      end
    end
  end

  def write_config(yaml_config_hash)
    File.write('.pronto.yml', {'pronto-undercover' => yaml_config_hash}.to_yaml)
  end

  def delete_config
    FileUtils.rm('.pronto.yml')
  end
end
