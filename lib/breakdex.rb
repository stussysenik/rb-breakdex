# frozen_string_literal: true

require_relative "breakdex/version"
require_relative "breakdex/registry"
require_relative "breakdex/component"
require_relative "breakdex/types"
require_relative "breakdex/graph"
require_relative "breakdex/query_engine"
require_relative "breakdex/validator"
require_relative "breakdex/differ"

module Breakdex
end

# Content layers — loaded after base types are defined
require_relative "breakdex/data_stores"
require_relative "breakdex/design_tokens"
require_relative "breakdex/motion"
require_relative "breakdex/screens"
require_relative "breakdex/identity"
