# frozen_string_literal: true

require 'pronto'
require 'undercover/options'
require 'undercover'
require 'pronto/patch_changeset'

module Pronto
  # Runner class for undercover
  class Undercover < Runner
    DEFAULT_LEVEL = :warning
    LCOV_REMOVED_WARNING = 'pronto-undercover: LCOV reports are no longer supported. ' \
                           'Replace the lcov option in .pronto.yml with simplecov ' \
                           'and the JSON report of SimpleCov::Formatter::Undercover'
    NO_COVERAGE_WARNING = 'pronto-undercover: no coverage report found at ' \
                          'coverage/coverage.json, set its path with the simplecov ' \
                          'option in .pronto.yml'

    def initialize(patches, _commit = nil)
      super
      @patch_changeset = Pronto::PatchChangeset.new(patches)
    end

    # @return Array[Pronto::Message]
    def run
      return [] unless runnable?

      @patches
        .select { |patch| valid_patch?(patch) }
        .map { |patch| patch_to_undercover_message(patch) }
        .flatten.compact
    rescue Errno::ENOENT => e
      warn("Could not open file! #{e}")
      []
    end

    private

    # Warns, and is false, when the configuration names no usable coverage report
    def runnable?
      return false if !@patches || @patches.none?

      error = coverage_config_error
      warn(error) if error
      error.nil?
    end

    def coverage_config_error
      return LCOV_REMOVED_WARNING if undercover_config&.key?('lcov')

      NO_COVERAGE_WARNING unless undercover_options.simplecov_resultset
    end

    def valid_patch?(patch)
      patch.additions.positive? && ruby_file?(patch.new_file_full_path)
    end

    def patch_to_undercover_message(patch) # rubocop:disable Metrics/MethodLength, Metrics/AbcSize
      offending_line_numbers(patch).map do |warning, msg_line_no|
        patch
          .added_lines
          .select { |line| line.new_lineno == msg_line_no }
          .map do |line|
            lines = untested_lines_for(warning)
            path = line.patch.delta.new_file[:path]
            msg = "#{warning.node.human_name} #{warning.node.name} missing tests " \
                  "for line#{'s' if lines.size > 1} #{lines.join(', ')} " \
                  "(coverage: #{warning.coverage_f})"
            Message.new(path, line, DEFAULT_LEVEL, msg, nil, self.class)
          end
      end
    end

    def undercover_warnings
      @undercover_warnings ||= ::Undercover::Report.new(
        @patch_changeset, undercover_options, coverage_adapter
      ).build.flagged_results
    end

    def coverage_adapter
      ::Undercover::SimplecovResultAdapter.parse(File.open(undercover_options.simplecov_resultset),
                                                 undercover_options)
    end

    def offending_line_numbers(patch)
      patch_lines = patch.added_lines.map(&:new_lineno)
      path = patch.new_file_full_path.to_s
      undercover_warnings
        .select { |warning| File.expand_path(warning.file_path) == path }
        .map do |warning|
          first_line_no = patch_lines.find { |l| warning.uncovered?(l) }
          [warning, first_line_no] if first_line_no
        end.compact
    end

    def untested_lines_for(warning)
      warning.coverage.map do |ln, _cov|
        ln if warning.uncovered?(ln)
      end.compact
    end

    OPTS_MAPPING = { # rubocop:disable Lint/UselessConstantScoping
      'exclude-files' => '-x',
      'include-files' => '-f',
      'max-warnings' => '-w',
      'simplecov' => '-s',
      'ruby-syntax' => '-r',
      'path' => '-p'
    }.freeze

    # Pronto::Runner#config is pronto's own configuration
    def undercover_config
      @undercover_config ||= Pronto::ConfigFile.new.to_h['pronto-undercover']
    end

    def undercover_options
      return ::Undercover::Options.new.parse([]) unless undercover_config

      opts = []
      OPTS_MAPPING.each do |key, flag|
        opts << "#{flag}#{undercover_config[key]}" if undercover_config[key]
      end
      @undercover_options ||= ::Undercover::Options.new.parse(opts)
    end
  end
end
