## ADDED Requirements

### Requirement: Table is a Component subclass with kind :table
The gem SHALL provide a `Table` class inheriting from `Component` with `kind` returning `:table`. Table subclasses SHALL auto-register in Registry.

#### Scenario: Table subclass registers with correct kind
- **WHEN** a class inherits from `Table` and declares `purpose`
- **THEN** `Registry.find(class_name).kind` returns `:table`

### Requirement: Table supports columns block DSL
Table SHALL provide a `columns` class method that accepts a block. Inside the block, method calls define column names with type and options. Options include: `primary_key`, `not_null`, `nullable`, `default`, `min_length`, `enum`, `since`, `semantics`, `references`, `on_delete`.

#### Scenario: Defining columns with types and options
- **WHEN** a Table calls `columns { id :text, primary_key: true; name :text, not_null: true }`
- **THEN** `TableSubclass._columns` contains column definitions for `:id` and `:name` with correct metadata

#### Scenario: Column with semantics
- **WHEN** a column includes `semantics: "days until 85% retention"`
- **THEN** the column metadata includes the semantics string, queryable by the query engine

### Requirement: Table supports index declaration
Table SHALL provide an `index` class method accepting a name symbol and an array of column symbols.

#### Scenario: Declaring an index
- **WHEN** a Table calls `index :idx_fsrs_cards_due, [:due]`
- **THEN** `TableSubclass._indexes` contains `{ name: :idx_fsrs_cards_due, columns: [:due] }`

### Requirement: Table supports foreign_key declaration
Table SHALL provide a `foreign_key` class method accepting a column symbol and `references:` keyword pointing to another table symbol.

#### Scenario: Declaring a foreign key
- **WHEN** a Table calls `foreign_key :content_hash, references: :asset_manifest_table`
- **THEN** `TableSubclass._foreign_keys` contains the reference, AND the Graph builds an edge from this table to asset_manifest_table

### Requirement: Table supports trigger declaration
Table SHALL provide a `trigger` class method accepting a name and description string.

#### Scenario: Declaring a trigger
- **WHEN** a Table calls `trigger :moves_name_unique_insert, "case-insensitive unique name"`
- **THEN** `TableSubclass._triggers` contains the trigger definition

### Requirement: Table supports concern annotation
Table SHALL provide a `concern` class method accepting one or more symbols. These are semantic annotations (not Ruby modules) indicating shared behavior patterns.

#### Scenario: Declaring concerns
- **WHEN** a Table calls `concern :SyncAware, :Archivable`
- **THEN** `TableSubclass._concerns` contains `[:SyncAware, :Archivable]`

#### Scenario: Registry query by concern
- **WHEN** multiple Tables declare `concern :SyncAware`
- **THEN** `Registry.tables_with_concern(:SyncAware)` returns all those Tables

### Requirement: Table columns accessible for verification
The stored column definitions SHALL be accessible as an array of hashes, each containing `:name`, `:type`, and all declared options, enabling verification specs to compare against Drift table definitions.

#### Scenario: Column data structure
- **WHEN** a Table has columns defined
- **THEN** `_columns` returns an array where each entry has at minimum `{ name: :column_name, type: :type_symbol }`
