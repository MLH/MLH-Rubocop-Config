# frozen_string_literal: true

module RuboCop
  module Cop
    module Custom
      # Limits a cop to the files under the app directory its DIRECTORY names, such as
      # app/models. The cop does this itself because an Include in this gem's .rubocop.yml is
      # resolved against the gem's own directory in an app that inherits it, and matches none of
      # the app's files. Source with no file is checked, as it is for an Include.
      module AppDirectory
        def relevant_file?(file)
          super && (file == RuboCop::AST::ProcessedSource::STRING_SOURCE_NAME ||
            file.match?(/(\A|\/)#{self.class::DIRECTORY}\//))
        end
      end
    end
  end
end
