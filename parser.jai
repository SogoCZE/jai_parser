Parser :: struct(User_Data_Type: Type) {
    lexer: *Lexer;
    node_visit: (node: *Node, user_data: User_Data_Type);
    user_data: User_Data_Type;
    inside_proc_args: bool;
    inside_proc_returns: bool;
    inside_proc_call: bool;
    inside_type_inst: bool;
    inside_for_modifier: bool;
    inside_if_condition: bool;

    depth: s64;
    depth_limit_reported: bool;

    min_precedence: Precedence = .LOWEST;
    operand_precedence: Precedence = .LOWEST;

    left_closing_token: *Token;
}

MAX_PARSE_DEPTH :: 1000;
DUMMY_PARENT_NODE: Node;

Node :: struct {

    Kind :: enum {
        UNINITIALIZATED;
        TYPE_INSTANTIATION;
        DECLARATION;
        COMPOUND_DECLARATION;
        COMPOUND_DECLARATION_ITEM;
        BLOCK;
        STRUCT;
        UNION;
        TAGGED_UNION_BINDING;
        ENUM;
        PUSH_CONTEXT;
        PROCEDURE;
        OPERATOR_OVERLOAD;
        PROCEDURE_CALL;
        QUICK_LAMBDA;
        RETURN_VALUE;
        ARRAY_TYPE;
        ARRAY_SUBSCRIPT;
        IDENTIFIER;
        LITERAL;
        BINARY_OPERATION;
        UNARY_OPERATION;
        POLYMORPHIC_CONSTANT;
        COMMENT;
        RETURN;
        CONTINUE;
        DEFER;
        USING;
        CAST;
        COMMA_SEPARATED_EXPRESSION;
        IF;
        CASE;
        BREAK;
        REMOVE;
        FOR;
        WHILE;
        INITIALIZE_ZERO;
        INLINE_ASSEMBLY;

        DIRECTIVE_IMPORT;
        DIRECTIVE_LOAD;
        DIRECTIVE_RUN;
        DIRECTIVE_CHAR;
        DIRECTIVE_AS;
        DIRECTIVE_PLACE;
        DIRECTIVE_OVERLAY;
        DIRECTIVE_TYPE;
        DIRECTIVE_CODE;
        DIRECTIVE_ADD_CONTEXT;
        DIRECTIVE_ASSERT;
        DIRECTIVE_BYTES;
        DIRECTIVE_LIBRARY;
        DIRECTIVE_NO_RESET;
        DIRECTIVE_INSERT;
        DIRECTIVE_LOCATION;
        DIRECTIVE_MODULE_PARAMETERS;
        DIRECTIVE_PLACEHOLDER;
        DIRECTIVE_PROCEDURE_OF_CALL;
        DIRECTIVE_PROCEDURE_NAME;
        DIRECTIVE_PROGRAM_EXPORT;
        DIRECTIVE_THIS;
        DIRECTIVE_POKE_NAME;
        DIRECTIVE_BAKE_ARGUMENTS;
        DIRECTIVE_BAKE_CONSTANTS;
        DIRECTIVE_DYNAMIC_SPECIALIZE;
        DIRECTIVE_CALLER_CODE;
        DIRECTIVE_CALLER_LOCATION;
        DIRECTIVE_FILE;
        DIRECTIVE_FILEPATH;
        DIRECTIVE_LINE;
        DIRECTIVE_THROUGH;
        DIRECTIVE_SET_SCOPE;
        DIRECTIVE_COMPILE_TIME;
        DIRECTIVE_DISCARD;
        DIRECTIVE_EXISTS;
        DIRECTIVE_CONTEXT;
        DIRECTIVE_STRING;
        DIRECTIVE_GET_SCOPE;
        DIRECTIVE_BIND_SCOPE;

        NOTE;
    }

    Location :: struct {
        l0,c0,l1,c1: int;
        file: string;
    }

    parent: *Node;

    location: Location;
    kind: Kind;
}

Note :: struct {
    using #as node: Node;
    kind = .NOTE;

    value: string;
}

Declaration :: struct {
    using #as node: Node;
    kind = .DECLARATION;

    name: string;
    const: bool;
    has_elsewhere: bool;
    elsewhere: string;
    elsewhere_alias: string;
    type_inst: *Node;
    expression: *Node;
    backticked: bool;
    notes: [] *Note;
    alignment: int; // @TODO: move this maybe into Type Instantiation struct?
}

Type_Instantiation :: struct {
    using #as node: Node;
    kind = .TYPE_INSTANTIATION;
    pointer: bool;
    expression: *Node;
}

Compound_Declaration :: struct {
    using #as node: Node;
    kind = .COMPOUND_DECLARATION;

    const: bool;
    members: [] *Node;

    type_inst: *Declaration;
}

Compound_Declaration_Item :: struct {
    using #as node: Node;
    kind = .COMPOUND_DECLARATION_ITEM;

    Item_Kind :: enum {
        DECLARATION;
        ASSIGN;
    }

    item_kind: Item_Kind;
    expression: *Node;
}

Comment :: struct {
    using #as node: Node;
    kind = .COMMENT;
    value: string;
}

Block :: struct {
    using #as node: Node;
    kind = .BLOCK;
    no_aoc: bool; // #no_aoc

    members: []*Node;
}

Identifier :: struct {
    using #as node: Node;
    kind = .IDENTIFIER;

    backticked: bool;
    name: string;
}

Return :: struct {
    using #as node: Node;
    kind = .RETURN;

    backticked: bool;
    invoker: bool; // return,invoker
    macro_constant: bool; // return,macro_constant
    returns: []*Node;
}

Using :: struct {
    using #as node: Node;
    kind = .USING;

    expression: *Node;
    filters: []*Node;
    filter_expression: *Node; // for cases like: using,except #run get_conflicting_names() Person;

    Filter_Type :: enum u8 {
        NONE   :: 0;
        ONLY   :: 1;
        EXCEPT :: 2;
        MAP    :: 3;
    }

    filter_type: Filter_Type = .NONE;

    no_parameters := false;  // If this using is marked 'no_parameters'.
}

Cast :: struct {
    using #as node: Node;
    kind = .CAST;

    auto: bool;
    function_style: bool;
    postfix: bool;

    expression: *Node;
    cast_expression: *Node;

    truncate: bool;
    no_check: bool;
    force: bool;
}

Break :: struct {
    using #as node: Node;
    kind = .BREAK;
    expression: *Node;
}

Remove :: struct {
    using #as node: Node;
    kind = .REMOVE;
    expression: *Node;
}

Continue :: struct {
    using #as node: Node;
    kind = .CONTINUE;
    expression: *Node;
}

Defer :: struct {
    using #as node: Node;
    kind = .DEFER;
    expression: *Node;
    backticked: bool;
    scope: *Node; // defer,scope(scope)
}

While :: struct {
    using #as node: Node;
    kind = .WHILE;
    expression: *Node;
    body: *Node;
    no_abc: bool; // #no_abc
}

For :: struct {
    using #as node: Node;
    kind = .FOR;

    is_v2: bool;
    by_pointer: bool;
    reversed: bool;
    no_abc: bool; // #no_abc
    no_aoc: bool; // #no_aoc

    expansion: *Node;
    value: *Node;
    index: *Node;
    iterator: *Node;
    body: *Node;
    by_pointer_condition: *Node;
    reversed_condition: *Node;
}

Procedure :: struct {
    using #as node: Node;
    kind = .PROCEDURE;

    Flags :: enum_flags {
        INLINE;
        MACRO;
        NO_CONTEXT;
        DEBUG_DUMP;
        CPP_RETURN_TYPE_IS_NON_POD;
        CPP_METHOD;
        NO_DEBUG;
        C_CALL;
        INTRINSIC;
        COMPILER;
        ELSEWHERE;
        FOREIGN;
        NO_CALL;
        DEPRECATED;
        MUST_CONSUME_ALL_RETURNS;
        NO_ALIAS;
        RUNTIME_SUPPORT;
        SYMMETRIC;
        NO_ABC;
        NO_AOC;
    }

    header_location: Node.Location;

    foreign_lib: string;
    foreign_library: *Identifier;
    foreign_alias: string;
    elsewhere: string;
    elsewhere_library: *Identifier;
    elsewhere_alias: string;
    intrinsic: string;
    intrinsic_is_string: bool;
    deprecated_note: string;

    flags: Flags;
    arguments: []*Node;
    returns: []*Return_Value;
    returns_surrounded_with_parens: bool;
    modify_block: *Block;
    body: *Block;
    notes: [] *Note;
}

Procedure_Call :: struct {
    using #as node: Node;
    kind = .PROCEDURE_CALL;

    inlined: bool;
    backticked: bool;
    procedure: *Node;
    arguments: [] *Node;
    context_changes: []*Node;
}

Quick_Lambda :: struct {
    using #as node: Node;
    kind = .QUICK_LAMBDA;

    arguments: [] *Node;
    _return: *Node;
}

Return_Value :: struct {
    using #as node: Node;
    kind = .RETURN_VALUE;

    must: bool;
    expression: *Node;
}

Struct :: struct {
    using #as node: Node;
    kind = .STRUCT;

    Flags :: enum_flags {
        TYPE_INFO_NO_SIZE_COMPLAINT;
        TYPE_INFO_PROCEDURES_ARE_VOID_POINTERS;
        TYPE_INFO_NONE;
        NO_PADDING;
    }

    flags: Flags;
    polymorphic_arguments: [] *Node;
    modify_block: *Block;
    block: *Block;

    notes: [..] *Note;
}

Union :: struct {
    using #as node: Node;
    kind = .UNION;
    polymorphic_arguments: [] *Node;
    tag: *Node;

    block: *Block;
    notes: [..] *Note;
}

Tagged_Union_Binding :: struct {
    using #as node: Node;
    kind = .TAGGED_UNION_BINDING;

    tag: *Node;
    member: *Node;
}

Enum :: struct {
    using #as node: Node;
    kind = .ENUM;

    specified: bool;
    is_enum_flags: bool;
    type: *Node;
    block: *Block;
    notes: [..] *Note;
}

If :: struct {
    using #as node: Node;
    kind = .IF;

    If_Kind :: enum u8 {
        UNKNOWN;
        IF;
        IFX;
        SWITCH;
    }

    no_aoc: bool; // #no_aoc
    compile_time: bool;
    condition: *Node;
    if_kind: If_Kind;
    marked_as_complete: bool;
    then_keyword_used: bool;
    _then: *Node;
    _else: *Node;
    else_location: Node.Location;
}

Case :: struct {
    using #as node: Node;
    kind = .CASE;

    expression: *Node;
    members: [] *Node;
}

Directive_Import :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_IMPORT;

    Import_Kind :: enum u8 {
        MODULE;
        FILE;
        DIR;
        STRING;
    }

    module_parameters: []*Node;
    program_parameters: []*Node;
    import_kind: Import_Kind;
    module: string;
}

Directive_Load :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_LOAD;

    file: string;
}

Directive_Set_Scope :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_SET_SCOPE;

    Scope_Set_Kind :: enum u8 {
        EXPORT;
        FILE;
        MODULE;
    }

    scope_kind: Scope_Set_Kind;
    members: [] *Node;
}

Directive_Context :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_CONTEXT;
}

Directive_String :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_STRING;

    cr: bool;
    escape_percent: bool;
    identifier: string;
    string_value: string;
}

Literal :: struct {
    using #as node: Node;
    kind = .LITERAL;

    Value_Type :: enum u8 {
        UNINITIALIZED;
        INT;
        FLOAT;
        STRING;
        BOOL;
        ARRAY;
        STRUCT;
    }

    value_type: Value_Type;
    float64_literal: bool;

    // NOTE: _string is separated from the union for the same reason as in Token. See the note there.
    _string:  string;
    using values: union {
        _float:   float64;
        _int:     int;
        _bool:    bool;

        struct_literal_info: Struct_Literal_Info;
        array_literal_info: Array_Literal_Info;
    };
}

// :array_literal_json_export_structure:
Struct_Literal_Info :: struct {
    type: *Node;
    body: [] *Node;
}

// :struct_literal_json_export_structure:
Array_Literal_Info :: struct {
    element_type: *Node;
    elements: [] *Node;
}

_Operator :: enum u8 {
    INVALID;

    DOT; // .
    RANGE; // ..

    ADDITION; // +
    SUBTRACTION; // -
    MULTIPLICATION; // *
    DIVISION; // /
    MODULO; // %
    LESS; // >
    GREATER; // <
    ASSIGN; // =
    BITWISE_AND; // &
    PIPE; // |
    BITWISE_NOT; // ~
    BITWISE_XOR; // ^
    NEGATE; // !

    BITWISE_AND_ASSIGNMENT; // &=
    BITWISE_XOR_ASSIGNMENT; // ^=
    PIPE_EQUAL; // |=
    GREATER_EQUAL; // >=
    LESS_EQUAL; // <=
    PLUS_EQUAL; // +=
    MINUS_EQUAL; // -=
    MOD_EQUAL; // %=
    DIV_EQUAL; // /=
    TIMES_EQUAL; // *=
    LOGICAL_AND; // &&
    LOGICAL_AND_ASSIGNMENT; // &&=
    LOGICAL_OR; // ||
    LOGICAL_OR_ASSIGNMENT; // ||=
    IS_EQUAL; // ==
    IS_NOT_EQUAL; // !=
    LEFT_SHIFT; // <<, POINTER_DEREFERENCE
    RIGHT_SHIFT; // >>
    LEFT_SHIFT_ASSIGNMENT; // <<=
    RIGHT_SHIFT_ASSIGNMENT; // >>=
    UNSIGNED_RIGHT_SHIFT; // >>>
    UNSIGNED_LEFT_SHIFT; // <<<
    UNSIGNED_RIGHT_SHIFT_ASSIGNMENT; // >>>=
    UNSIGNED_LEFT_SHIFT_ASSIGNMENT; // <<<=

    ARRAY_SUBSCRIPT; // []
    ARRAY_SUBSCRIPT_ADDRESS; // *[]
    ARRAY_SUBSCRIPT_ASSIGNMENT; // []=
}

Precedence :: enum s32 {
    LOWEST;
    ASSIGNMENT;
    RANGE;
    LOGICAL_OR;
    LOGICAL_AND;
    COMPARISON;
    ADDITIVE;
    MODULO;
    MULTIPLICATIVE;
    BITWISE;
    SIGN;
    POINTER;
    DEREFERENCE;
    MEMBER;
    ENUM_MEMBER;
}

binary_precedence :: (op: _Operator) -> Precedence {
    if op == {
        case .DOT; return .MEMBER;

        case .BITWISE_AND; #through;
        case .BITWISE_XOR; #through;
        case .PIPE; #through;
        case .BITWISE_NOT; #through;
        case .LEFT_SHIFT; #through;
        case .RIGHT_SHIFT; #through;
        case .UNSIGNED_LEFT_SHIFT; #through;
        case .UNSIGNED_RIGHT_SHIFT;
            return .BITWISE;

        case .MULTIPLICATION; #through;
        case .DIVISION;
            return .MULTIPLICATIVE;

        case .MODULO; return .MODULO;

        case .ADDITION; #through;
        case .SUBTRACTION;
            return .ADDITIVE;

        case .LESS; #through;
        case .GREATER; #through;
        case .LESS_EQUAL; #through;
        case .GREATER_EQUAL; #through;
        case .IS_EQUAL; #through;
        case .IS_NOT_EQUAL;
            return .COMPARISON;

        case .LOGICAL_AND; return .LOGICAL_AND;
        case .LOGICAL_OR; return .LOGICAL_OR;
        case .RANGE; return .RANGE;

        case .ASSIGN; #through;
        case .BITWISE_AND_ASSIGNMENT; #through;
        case .BITWISE_XOR_ASSIGNMENT; #through;
        case .PIPE_EQUAL; #through;
        case .PLUS_EQUAL; #through;
        case .MINUS_EQUAL; #through;
        case .MOD_EQUAL; #through;
        case .DIV_EQUAL; #through;
        case .TIMES_EQUAL; #through;
        case .LOGICAL_AND_ASSIGNMENT; #through;
        case .LOGICAL_OR_ASSIGNMENT; #through;
        case .LEFT_SHIFT_ASSIGNMENT; #through;
        case .RIGHT_SHIFT_ASSIGNMENT; #through;
        case .UNSIGNED_RIGHT_SHIFT_ASSIGNMENT; #through;
        case .UNSIGNED_LEFT_SHIFT_ASSIGNMENT;
            return .ASSIGNMENT;
    }

    return .LOWEST;
}

unary_precedence :: (op: Unary_Operation.Operation) -> Precedence {
    if op == {
        case .NEGATE; return .ADDITIVE;
        case .POINTER; #through;
        case .BITWISE_NOT;
            return .POINTER;
        case .POINTER_DEREFERENCE; return .DEREFERENCE;
        case .DOT; return .ENUM_MEMBER;
    }

    return .SIGN; // + - and ..
}

Binary_Operation :: struct {
    using #as node: Node;
    kind = .BINARY_OPERATION;

    left: *Node;
    operation: _Operator = .INVALID;
    right: *Node;
}

// @TODO: Maybe rename this? Because it can be also a baked argument:
// proc :: ($baked: i32)
// or Polymorphic_Constant
// proc :: (poly_arg: $T)
Polymorphic_Constant :: struct {
    using #as node: Node;
    kind = .POLYMORPHIC_CONSTANT;

    maybe_constant: bool;
    restrictions_interface: bool;
    restriction: *Node;

    expression: *Node;
}

// Musíme vyřešit predecenci Unary Operatoru vs dot...!!! Důležité!!!!
Unary_Operation :: struct {
    using #as node: Node;
    kind = .UNARY_OPERATION;

    Operation :: enum {
        INVALID;

        PLUS;
        MINUS;
        NEGATE;
        DOT;
        POINTER;
        POINTER_DEREFERENCE;
        ELLIPSIS;
        BITWISE_NOT;
    }

    operation: Operation = .INVALID;
    expression: *Node;
    is_prefix_dereference: bool;
}

Comma_Separated_Expression :: struct {
    using #as node: Node;
    kind = .COMMA_SEPARATED_EXPRESSION;

    members: []*Node;
    surrounded_with_parens: bool;
}

Directive_Run :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_RUN;

    stallable: bool;
    host: bool;
    expression: *Node;
    returns: []*Return_Value;
    returns_surrounded_with_parens: bool;
}

Directive_Char :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_CHAR;
    string_literal: *Node; // @TODO: Can this be String_Literal upfront?
}

Directive_As :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_AS;

    expression: *Node; // @TODO: Can this be String_Literal upfront?
}

// @TODO: Should this contain the placed field?
Directive_Place :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_PLACE;

    expression: *Node;
}

Directive_Overlay :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_OVERLAY;

    field: *Node;
    expression: *Node;
}

Directive_Type :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_TYPE;

    isa: bool;
    distinct: bool;
    expression: *Node;
}

Directive_Code :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_CODE;

    typed: bool;
    _null: bool;
    expression: *Node;
}

Initialize_Zero :: struct {
    using #as node: Node;
    kind = .INITIALIZE_ZERO;
}

Directive_Add_Context :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_ADD_CONTEXT;
    expression: *Node;
}

Directive_Assert :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_ASSERT;

    condition: *Node;
    message: string;
}

Directive_Bake_Arguments :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_BAKE_ARGUMENTS;

    expression: *Node;
}

Directive_Bake_Constants :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_BAKE_CONSTANTS;

    expression: *Node;
}

Directive_Bytes :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_BYTES;

    expression: *Node;
}

Directive_Library :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_LIBRARY;

    link_always: bool;
    system: bool;
    no_static_library: bool;
    no_dll: bool;
    name: string;
}

Directive_No_Reset :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_NO_RESET;

    expression: *Node;
}

Directive_Insert :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_INSERT;

    Insert_Kind :: enum {
        UNKNOWN;
        STRING;
        CODE;
    }

    type: Insert_Kind; // Set when using -> Code or -> string
    scoped: bool; // #insert,scope()
    scope: *Node; // #insert,scope(scope)
    for_expansion_break: *Node; // #insert(break=break value, continue=continue value, remove=remove value) inside for expansions
    for_expansion_continue: *Node;
    for_expansion_remove: *Node;
    expression: *Node;
}

Directive_Location :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_LOCATION;

    expression: *Node;
}

Directive_Module_Parameters :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_MODULE_PARAMETERS;

    has_module_parameters: bool;
    module_parameters: []*Node;

    has_program_parameters: bool;
    program_parameters: []*Node;

    body: *Node;
}

Directive_Placeholder :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_PLACEHOLDER;

    expression: *Node;
}

Directive_Procedure_Of_Call :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_PROCEDURE_OF_CALL;

    expression: *Node;
}

Directive_Procedure_Name :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_PROCEDURE_NAME;

    expression: *Node;
}

Directive_Program_Export :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_PROGRAM_EXPORT;

    exported_name: string;
    expression: *Node;
}

Directive_This :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_THIS;

    arguments: [] *Node; // In-case of #this(10, 20) - where #this is procedure.
}

Directive_Poke_Name :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_POKE_NAME;

    module: string;
    name: string;
    operator_overload: *Node;
}

Directive_Dynamic_Specialize :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_DYNAMIC_SPECIALIZE;

    expression: *Node;
}

Directive_Caller_Code :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_CALLER_CODE;
}

Directive_Caller_Location :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_CALLER_LOCATION;
}

Directive_File :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_FILE;
}

Directive_Filepath :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_FILEPATH;
}

Directive_Compile_Time :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_COMPILE_TIME;
}

Directive_Discard :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_DISCARD;
    expression: *Node;
}

Directive_Line :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_LINE;
}

Directive_Through :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_THROUGH;
}

Directive_Exists :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_EXISTS;

    wait_for: *Node;
    expression: *Node;
}

Directive_Get_Scope :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_GET_SCOPE;

    Scope_Get_Kind :: enum u8 {
        CURRENT;   // #scope_current
        IDENT;     // #scope_ident
        ARGUMENTS; // #scope_arguments
        RETURNS;   // #scope_returns
        CONSTANTS; // #scope_constants
        BODY;      // #scope_body
        PARENT;    // #scope_parent
        CALLER;    // #scope_caller
        MAKE;      // #scope_make
    }

    scope_kind: Scope_Get_Kind;
    argument: *Node;
}

// #scope_bind(scope)(ident, ident, ...)
Directive_Bind_Scope :: struct {
    using #as node: Node;
    kind = .DIRECTIVE_BIND_SCOPE;

    scope: *Node;
    idents: []*Node;
}

Array_Type :: struct {
    using #as node: Node;
    kind = .ARRAY_TYPE;

    dimension: *Node;
    element_type: *Node;
    resizable: bool;
}

Array_Subscript :: struct {
    using #as node: Node;
    kind = .ARRAY_SUBSCRIPT;

    expression: *Node; // @TODO: rename this to array?
    subscript: *Node;
}

Push_Context :: struct {
    using #as node: Node;
    kind = .PUSH_CONTEXT;

    backticked: bool;
    defer_pop: bool;
    defer_pop_scope: *Node; // push_context,defer_pop(scope)
    pushed: *Node;
    block: *Block;
}

Operator_Overload :: struct {
    using #as node: Node;
    kind = .OPERATOR_OVERLOAD;

    operation: _Operator;
    procedure: *Node;
}

Inline_Assembly :: struct {
    using #as node: Node;
    kind = .INLINE_ASSEMBLY;

    expression: *Node;
    body: string; // @TODO: @InComplete: We currently don't parse content of inline assembly blocks.
    no_barrier: bool; // #asm,no_barrier
}

parse :: (parser: *Parser, parent: *Node, no_comma_separated := false) -> *Node {
    current_token := peek_token(parser.lexer);

    parser.depth += 1;
    defer parser.depth -= 1;

    if parser.depth > MAX_PARSE_DEPTH {
        if !parser.depth_limit_reported {
            parser.depth_limit_reported = true;
            if current_token {
                log_error("Parser: maximum nesting depth (%) exceeded at %:%:%", MAX_PARSE_DEPTH, parser.lexer.file, current_token.l0, current_token.c0);
            } else {
                log_error("Parser: maximum nesting depth (%) exceeded at end of file", MAX_PARSE_DEPTH);
            }
        }
        parser.lexer.has_syntax_errors = true;
        eat_token(parser.lexer);
        return null;
    }

    saved_min_precedence := parser.min_precedence;
    parser.min_precedence = parser.operand_precedence;
    parser.operand_precedence = .LOWEST;
    defer parser.min_precedence = saved_min_precedence;

    base_node := parse_node(parser, parent);
    if !base_node return null;
    base_node.parent = parent;

    set_start_location(parser, base_node, current_token);

    can_contain_comma_separated_expression :: (kind: Node.Kind) -> bool {
        if kind == .BLOCK return true;
        if kind == .CASE return true;
        if kind == .FOR return true;
        if kind == .IF return true;
        if kind == .WHILE return true;
        if kind == .COMPOUND_DECLARATION return true;
        if kind == .DECLARATION return true;
        if kind == .DIRECTIVE_SET_SCOPE return true;
        // if kind == .STRUCT return true;
        // if kind == .ENUM return true;
        // if kind == .UNION return true;
        // if kind == .BINARY_OPERATION return true;
        return false;
    }

    is_start_of_comma_separated :: (lexer: *Lexer) -> bool {
        if is_token(lexer, #char ",") return true;

        if !is_token(lexer, #char "=") && !is_token(lexer, #char ":") return false;
        if is_token(lexer, #char ",", 1) return true;

        return false;
    }

    // NOTE: no_comma_separated is a way for an expression to override the result of can_contain_comma_separated_expression.
    // Right now it is used in:
    // - for loops that use *= or <=.
    //   For example: for *=DO_POINTER, <=DO_REVERSE things print(it);
    //   In this case *=DO_POINTER, <=DO_REVERSE would be parsed as a comma separated expression because can_contain_comma_separated_expression allows for loops but we only want to allow comma separated expression in the for loop body and not in the iterator part.
    // - ifx statements
    //   For example: array_add(*list, .{ifx a else b, c, d, e});
    //   In this case the else expression would be parsed as a comma separated expression 'b, c, d, e' but we only want it to be 'b'

    comma_separated := parent && !no_comma_separated && can_contain_comma_separated_expression(parent.kind);
    // Comma Separated Expression, Compound Declaration ...
    if (parent == null || comma_separated) && !parser.inside_proc_args && !parser.inside_proc_returns && is_start_of_comma_separated(parser.lexer) {
        unprocessed_tokens: [..]Token;
        nodes: [..] *Node;

        nodes_types: Table(int, Compound_Declaration_Item.Item_Kind);

        if maybe_eat_token(parser.lexer, #char "=") {
            table_add(*nodes_types, 0, .ASSIGN);
        } else if maybe_eat_token(parser.lexer, #char ":") {
            table_add(*nodes_types, 0, .DECLARATION);
        }

        eat_token(parser.lexer, #char ",");
        array_add(*nodes, base_node);

        skip_brackets: int;
        item_index := 1;

        while !end(parser.lexer) {

            is_end :: (lexer: *Lexer, $peek := 0) -> bool {
                // @TODO: Anything else?
                if is_operator_assignment(peek_token(lexer, peek)) return true;
                if is_token(lexer, #char ":", peek) return true;
                if is_token(lexer, #char ";", peek) return true;
                if is_token(lexer, #char ")", peek) return true; // @TODO: maybe check for this only if we open the comma_separated_expression with the ( ...
                if is_token(lexer, .DECLARATION_AND_ASSIGN, peek) return true;
                if is_token(lexer, .CONSTANT_DECLARATION, peek) return true;

                return false;
            }

            // For stuff like cast(float)x, cast(float)y inside comma separated expression.
            if is_token(parser.lexer, #char "(") skip_brackets += 1;
            if is_token(parser.lexer, #char ")") && skip_brackets > 0 {
                skip_brackets -= 1;
                array_add(*unprocessed_tokens, eat_token(parser.lexer));
                continue;
            }

            if is_token(parser.lexer, #char ":") {

                if is_token(parser.lexer, #char ",", 1) || is_end(parser.lexer, 1) {
                    eat_token(parser.lexer, #char ":");
                    table_add(*nodes_types, item_index, .DECLARATION);
                } else {
                    break;
                }

            }

            if is_token(parser.lexer, #char "=") {

                if is_token(parser.lexer, #char ",", 1) || is_end(parser.lexer, 1) {
                    eat_token(parser.lexer, #char "=");
                    table_add(*nodes_types, item_index, .ASSIGN);
                } else {
                    break;
                }

            }

            if maybe_eat_token(parser.lexer, #char ",") {
                parse_token_array(parser, *nodes, unprocessed_tokens);
                array_reset(*unprocessed_tokens);
                item_index += 1;
                continue;
            }

            if is_end(parser.lexer) break;

            array_add(*unprocessed_tokens, eat_token(parser.lexer));
        }

        // Left overs
        parse_token_array(parser, *nodes, unprocessed_tokens);

        transform_nodes_into_items :: (parser: *Parser, parent: *Node, nodes_types: Table(int, Compound_Declaration_Item.Item_Kind), nodes: []*Node, default: Compound_Declaration_Item.Item_Kind) {
            for node: nodes {
                item := New(Compound_Declaration_Item);
                item.parent = parent;

                ok, item_kind := table_find(*nodes_types, it_index);
                if ok {
                    item.item_kind = item_kind;
                } else {
                    item.item_kind = default;
                }

                set_start_location(parser, item, node);
                set_end_location(parser, item, node);

                node.parent = item;
                item.expression = node;

                parser.node_visit(item, parser.user_data);
                parser.node_visit(node, parser.user_data);

                nodes[it_index] = item;
            }
        }


        // Compound Declaration
        is_compound_declaration: bool;
        final_token := peek_token(parser.lexer);
        default_compound_declaration_item_kind: Compound_Declaration_Item.Item_Kind;
        if maybe_eat_token(parser.lexer, #char ":") ||
           maybe_eat_token(parser.lexer, .DECLARATION_AND_ASSIGN) ||
           maybe_eat_token(parser.lexer, .CONSTANT_DECLARATION) {
            // NOTE: If the expression ends with : or := it doesn't matter what was before, we want to treat the expression as compound declaration.
            is_compound_declaration = true;
            default_compound_declaration_item_kind = .DECLARATION;
        } else if is_token(parser.lexer, #char "=") {
            // NOTE: If the expression ends with = we only want to treat it as compound declaration if any of the previous elements had a :. For example a: b = 1, 2;
            is_compound_declaration = nodes_types.count > 0;
            if is_compound_declaration eat_token(parser.lexer, #char "=");
            default_compound_declaration_item_kind = .ASSIGN;
        }

        if is_compound_declaration {
            compound_declaration := New(Compound_Declaration);

            transform_nodes_into_items(parser, compound_declaration, nodes_types, nodes, default_compound_declaration_item_kind);

            compound_declaration.members = nodes;
            compound_declaration.parent = parent;
            if final_token.kind == {
                case #char ":";
                    compound_declaration.type_inst = parse_type_instantiation(parser, null, true);
                    compound_declaration.const = compound_declaration.type_inst.const;
                case .DECLARATION_AND_ASSIGN; #through;
                case #char "=";
                    compound_declaration.type_inst = parse_declaration_and_assign(parser, null, true);
                case .CONSTANT_DECLARATION;
                    compound_declaration.type_inst = parse_constant_declaration(parser, null, true);
                    compound_declaration.const = true;
            }

            compound_declaration.type_inst.parent = compound_declaration;

            set_start_location(parser, compound_declaration, base_node);
            set_end_location(parser, compound_declaration, peek_token(parser.lexer, -1));
            parser.node_visit(compound_declaration, parser.user_data);

            return compound_declaration;
        }

        comma_separated_expression := New(Comma_Separated_Expression);

        for nodes it.parent = comma_separated_expression;
        comma_separated_expression.members = nodes;

        if is_operator_assignment(peek_token(parser.lexer)) {
            binary_operation := New(Binary_Operation);

            binary_operation.parent = parent;
            binary_operation.left = comma_separated_expression;
            binary_operation.operation = create_operator_from_token(eat_token(parser.lexer));
            binary_operation.right = parse(parser, null);

            if binary_operation.left {
                binary_operation.left.parent  = binary_operation;
            }

            if binary_operation.right {
                binary_operation.right.parent = binary_operation;
            }

            set_start_location(parser, binary_operation, base_node);
            set_end_location(parser, binary_operation, peek_token(parser.lexer, -1));
            parser.node_visit(binary_operation, parser.user_data);

            return binary_operation;
        }

        comma_separated_expression.parent = parent;

        set_start_location(parser, comma_separated_expression, base_node);
        set_end_location(parser, comma_separated_expression, peek_token(parser.lexer, -1));
        parser.node_visit(comma_separated_expression, parser.user_data);

        return comma_separated_expression;
    }

    parser.node_visit(base_node, parser.user_data);
    set_end_location(parser, base_node, peek_token(parser.lexer, -1));

    return base_node;
}

#scope_module

parse_token_array :: (parser: *Parser, to: *[..] *Node, from: [..]Token) {

    // @TODO: Is there any buildin compiler util for this?
    get_type_from_pointer_type :: (info: Type) -> Type {
        p := cast(*Type_Info_Pointer) info;
        return get_type(p.pointer_to);
    }

    local_parser: #run get_type_from_pointer_type(type_of(parser)); // @TODO: is this ok?
    local_parser.node_visit = parser.node_visit;
    local_parser.user_data = parser.user_data;
    local_parser.depth = parser.depth;
    local_parser.lexer = New(Lexer);
    local_parser.lexer.tokens = from;
    local_parser.lexer.file = parser.lexer.file;

    while !end(local_parser.lexer) {
        node := parse(*local_parser, *DUMMY_PARENT_NODE); // @TODO: Parent hack!
        if !node continue;
        array_add(to, node);
    }
}


set_start_location :: (parser: *Parser, node: *Node, token: *Token) {
    set_start_location(parser, *node.location, token);
}

set_start_location :: (parser: *Parser, location: *Node.Location, token: *Token) {
    if !token return;
    location.file = parser.lexer.file;
    location.l0 = token.l0;
    location.c0 = token.c0;
}

set_start_location :: (parser: *Parser, using node: *Node, from_node: *Node) {
    if !from_node return;
    location.file = from_node.location.file;
    location.l0 = from_node.location.l0;
    location.c0 = from_node.location.c0;
}

set_end_location :: (parser: *Parser, node: *Node, token: *Token) {
    set_end_location(parser, *node.location, token);
}

set_end_location :: (parser: *Parser, location: *Node.Location, token: *Token) {
    if !token return;
    location.file = parser.lexer.file;
    location.l1 = token.l1;
    location.c1 = token.c1;
}

set_end_location :: (parser: *Parser, using node: *Node, from_node: *Node) {
    if !from_node return;
    location.file = from_node.location.file;
    location.l1 = from_node.location.l1;
    location.c1 = from_node.location.c1;
}

delimited :: (parser: *Parser, open: Token.Kind, close: Token.Kind, separator: Token.Kind = 0, parent: *Node) -> []*Node {
    nodes: [..]*Node;

    // Nested brackets can't end with the switch block
    saved_inside_if_condition := parser.inside_if_condition;
    parser.inside_if_condition = false;
    defer parser.inside_if_condition = saved_inside_if_condition;

    eat_token(parser.lexer, open);

    while !end(parser.lexer) {
        if is_closing_token(peek_token(parser.lexer)) break; // Its own or one of an enclosing construct.

        if separator != 0 && is_token(parser.lexer, separator) {
            eat_token(parser.lexer, separator);
            continue;
        }

        node := parse(parser, parent);
        if node == null continue;
        array_add(*nodes, node);

        if is_token(parser.lexer, close) break;
    }

    maybe_eat_token(parser.lexer, close);

    return nodes;
}

delimited_arguments :: (parser: *Parser, parent: *Node) -> []*Node {
    saved_inside_proc_args := parser.inside_proc_args;
    parser.inside_proc_args = true;
    defer parser.inside_proc_args = saved_inside_proc_args;
    return delimited(parser, #char "(", #char ")", #char ",", parent);
}

parse_until :: (parser: *Parser, stop: (token: *Token) -> bool, separator: Token.Kind = 0, parent: *Node) -> []*Node {
    nodes: [..]*Node;

    // Arguments and literal bodies cant end with the switch block
    saved_inside_if_condition := parser.inside_if_condition;
    parser.inside_if_condition = false;
    defer parser.inside_if_condition = saved_inside_if_condition;

    while !end(parser.lexer) {
        token := peek_token(parser.lexer);
        if !token || stop(token) || is_closing_token(token) break;

        if separator != 0 && is_token(parser.lexer, separator) {
            eat_token(parser.lexer, separator);
            continue;
        }

        node := parse(parser, parent);
        if node == null continue;
        array_add(*nodes, node);

        if !peek_token(parser.lexer) || stop(peek_token(parser.lexer)) break;
    }

    return nodes;
}

create_operator_from_token :: (using token: Token) -> _Operator {

    // @InComplete
    // @TODO: this is totally silly we could use some sort of metaprogramming to make this automaticly...
    if kind == {
        case #char ">";                           return .GREATER;
        case #char "<";                           return .LESS;
        case #char "+";                           return .ADDITION;
        case #char "-";                           return .SUBTRACTION;
        case #char "*";                           return .MULTIPLICATION;
        case #char "/";                           return .DIVISION;
        case #char "%";                           return .MODULO;
        case #char "=";                           return .ASSIGN;
        case #char ".";                           return .DOT;
        case #char "&";                           return .BITWISE_AND;
        case #char "|";                           return .PIPE;
        case #char "~";                           return .BITWISE_NOT;
        case #char "!";                           return .NEGATE;
        case #char "^";                           return .BITWISE_XOR;

        case .BITWISE_AND_ASSIGNMENT;             return .BITWISE_AND_ASSIGNMENT;
        case .BITWISE_XOR_ASSIGNMENT;             return .BITWISE_XOR_ASSIGNMENT;
        case .PIPE_EQUAL;                         return .PIPE_EQUAL;
        case .GREATER_EQUAL;                      return .GREATER_EQUAL;
        case .LESS_EQUAL;                         return .LESS_EQUAL;
        case .PLUS_EQUAL;                         return .PLUS_EQUAL;
        case .MINUS_EQUAL;                        return .MINUS_EQUAL;
        case .MOD_EQUAL;                          return .MOD_EQUAL;
        case .DIV_EQUAL;                          return .DIV_EQUAL;
        case .TIMES_EQUAL;                        return .TIMES_EQUAL;
        case .LOGICAL_AND;                        return .LOGICAL_AND;
        case .LOGICAL_AND_ASSIGNMENT;             return .LOGICAL_AND_ASSIGNMENT;
        case .LOGICAL_OR;                         return .LOGICAL_OR;
        case .LOGICAL_OR_ASSIGNMENT;              return .LOGICAL_OR_ASSIGNMENT;
        case .IS_EQUAL;                           return .IS_EQUAL;
        case .IS_NOT_EQUAL;                       return .IS_NOT_EQUAL;
        case .DOUBLE_DOT;                         return .RANGE;

        case .LEFT_SHIFT;                         return .LEFT_SHIFT;
        case .RIGHT_SHIFT;                        return .RIGHT_SHIFT;
        case .LEFT_SHIFT_ASSIGNMENT;              return .LEFT_SHIFT_ASSIGNMENT;
        case .RIGHT_SHIFT_ASSIGNMENT;             return .RIGHT_SHIFT_ASSIGNMENT;
        case .UNSIGNED_RIGHT_SHIFT;               return .UNSIGNED_RIGHT_SHIFT;
        case .UNSIGNED_LEFT_SHIFT;                return .UNSIGNED_LEFT_SHIFT;
        case .UNSIGNED_RIGHT_SHIFT_ASSIGNMENT;    return .UNSIGNED_RIGHT_SHIFT_ASSIGNMENT;
        case .UNSIGNED_LEFT_SHIFT_ASSIGNMENT;     return .UNSIGNED_LEFT_SHIFT_ASSIGNMENT;
    }

    log_error(tprint("Invalid operator '%' %:%.", token_kind_to_string(kind), l0, c0));

    return .INVALID;
}

parse_node :: (parser: *Parser, parent: *Node) -> *Node {

    // Declaration, Binary Operation, Unary Operation, Identifier
    if is_identifier(parser.lexer) {
        ident := eat_token(parser.lexer, .IDENTIFIER);

        // struct or array literal
        if is_token(parser.lexer, .BEGIN_STRUCT_LITERAL) || is_token(parser.lexer, .BEGIN_ARRAY_LITERAL) {
            return parse_array_or_struct_literal(parser, parse_identifier(parser, ident));
        }

        // Interface restriction in polymorphic constants. Without this check $T/interface X is parsed as a binary operation.
        if is_token(parser.lexer, #char "/") && parent && parent.kind == .POLYMORPHIC_CONSTANT {
            return parse_identifier(parser, ident);
        }

        equals_with_comma := is_token(parser.lexer, #char "=") && is_token(parser.lexer, #char ",", 1);
        // Binary operation
        if is_operator(peek_token(parser.lexer)) && !equals_with_comma {
            operator_token := peek_token(parser.lexer);
            if operator_token.kind == #char "." || !parser.inside_type_inst {
                return parse_binary_operation(parser, parse_identifier(parser, ident));
            }
        }

        // Array Subscript
        if is_token(parser.lexer, #char "[") {
            return parse_array_subscript(parser, parse_identifier(parser, ident));
        }

        if is_token(parser.lexer, .QUICK_LAMBDA) {
            identifier := parse_identifier(parser, ident);
            arguments := NewArray(1, *Node);
            arguments[0] = identifier;
            return parse_quick_lambda(parser, arguments);
        }

        if is_token(parser.lexer, #char "(") {
            return parse_procedure_call(parser, parse_identifier(parser, ident));
        }

        if is_token(parser.lexer, .CONSTANT_DECLARATION) {
            return parse_constant_declaration(parser, ident);
        }

        if is_token(parser.lexer, .DECLARATION_AND_ASSIGN) {
            return parse_declaration_and_assign(parser, ident);
        }

        if is_token(parser.lexer, #char ":") && !is_token(parser.lexer, #char ",", 1) && !parser.inside_type_inst {
            return parse_type_instantiation(parser, ident);
        }

        return parse_identifier(parser, ident);
    }

    // Procedure
    if is_token(parser.lexer, #char "(") {
        return parse_procedure(parser);
    }

    // inline, no_inline
    if is_token(parser.lexer, .KEYWORD_INLINE) || is_token(parser.lexer, .KEYWORD_NO_INLINE) {
        return parse_inline(parser);
    }

    // Push Context
    if is_token(parser.lexer, .KEYWORD_PUSH_CONTEXT) {
        return parse_push_context(parser);
    }

    if is_token(parser.lexer, .KEYWORD_OPERATOR) {
        return parse_operator_overload(parser);
    }

    // Polymorphic_Constant
    if is_token(parser.lexer, #char "$") {
        return parse_polymorphic_constant(parser, false);
    }

    // INITIALIZE ZERO
    if is_token(parser.lexer, .TRIPLE_MINUS) {
        return parse_initialize_zero(parser);
    }

    // Polymorphic_Constant
    if is_token(parser.lexer, .DOUBLE_DOLLAR) {
        return parse_polymorphic_constant(parser, true);
    }

    // Struct or Array literal
    if is_token(parser.lexer, .BEGIN_STRUCT_LITERAL) || is_token(parser.lexer, .BEGIN_ARRAY_LITERAL) {
        return parse_array_or_struct_literal(parser, null);
    }

    // Unary Operation
    if is_unary_operator(parser) {
        // // Array or Struct literal
        // if is_token(parser.lexer, #char ".") && is_token(parser.lexer, token => token.kind == #char "[" || token.kind == #char "{", 1) {
        //     return parse_array_or_struct_literal(parser, null);
        // }

        return parse_unary_operation(parser);
    }

    // If
    if is_token(parser.lexer, .KEYWORD_IF) || is_token(parser.lexer, .KEYWORD_IFX) {
        return parse_if(parser);
    }

    // Case
    if is_token(parser.lexer, .KEYWORD_CASE) {
        return parse_case(parser);
    }

    // While
    if is_token(parser.lexer, .KEYWORD_WHILE) {
        return parse_while(parser);
    }

    // For
    if is_token(parser.lexer, .KEYWORD_FOR) {
        return parse_for(parser);
    }

    // Struct
    if is_token(parser.lexer, .KEYWORD_STRUCT) {
        return parse_struct(parser);
    }

    // Union
    if is_token(parser.lexer, .KEYWORD_UNION) {
        return parse_union(parser);
    }

    // Enum
    if is_token(parser.lexer, .KEYWORD_ENUM) {
        return parse_enum(parser, false);
    }

    // Enum_Flags
    if is_token(parser.lexer, .KEYWORD_ENUM_FLAGS) {
        return parse_enum(parser, true);
    }

    // Return
    if is_token(parser.lexer, .KEYWORD_RETURN) {
        return parse_return(parser);
    }

    // Using
    if is_token(parser.lexer, .KEYWORD_USING) {
        return parse_using(parser);
    }

    // Break
    if is_token(parser.lexer, .KEYWORD_BREAK) {
        return parse_break(parser);
    }

    // Remove
    if is_token(parser.lexer, .KEYWORD_REMOVE) {
        return parse_remove(parser);
    }

    // Continue
    if is_token(parser.lexer, .KEYWORD_CONTINUE) {
        return parse_continue(parser);
    }

    // Defer
    if is_token(parser.lexer, .KEYWORD_DEFER) {
        return parse_defer(parser);
    }

    // Cast
    if is_token(parser.lexer, .KEYWORD_CAST) {
        return parse_cast(parser);
    }

    // Auto Cast (xx)
    if is_token(parser.lexer, .KEYWORD_AUTO_CAST) {
        return parse_cast(parser, true);
    }

    // Directive
    if is_token(parser.lexer, .DIRECTIVE) {
        return parse_directive(parser);
    }

    // String literal
    if is_token(parser.lexer, .STRING) {
        return parse_literal(parser);
    }

    // Numeric literal
    if is_token(parser.lexer, .NUMBER) {
        return parse_literal(parser);
    }

    // True literal
    if is_token(parser.lexer, .KEYWORD_TRUE) {
        return parse_literal(parser);
    }

    // False literal
    if is_token(parser.lexer, .KEYWORD_FALSE) {
        return parse_literal(parser);
    }

    // Block or dotless struct literal
    if is_token(parser.lexer, #char "{") {
   		return parse_block_or_dotless_struct_literal(parser, parent);
    }

    // Array_Type or dotless array literal
    if is_token(parser.lexer, #char "[") {
        if is_dotless_array_literal(parser.lexer) {
            return parse_array_or_struct_literal(parser, null);
        }

        return parse_array_type(parser);
    }

    // Comment
    if is_token(parser.lexer, .COMMENT) {
        return parse_comment(parser);
    }

    token := peek_token(parser.lexer);
    if is_closing_token(token) && parser.left_closing_token != token {
        parser.left_closing_token = token;
        return null;
    }

    eat_token(parser.lexer);

    return null;
}

parse_comment :: (parser: *Parser) -> *Comment {
    comment_token := eat_token(parser.lexer, .COMMENT);
    comment := New(Comment);
    comment.value = comment_token.string_value;
    return comment;
}

// parse_type :: (parser: *Parser, parent: *Node) -> *Node {
//     token := peek_token(parser.lexer);
//     if !token return null;

//     type_inst := New(Type_Instantiation);
//     type_inst.parent = parent;
//     if maybe_eat_token(parser.lexer, #char "*") {
//         type_inst.pointer = true;
//         token = peek_token(parser.lexer);
//     }

//     if token.kind == .IDENTIFIER {
//         next := peek_token(parser.lexer, 1);
//         if next.kind == #char "(" {
//             // TODO: Polymorphic structs (t: Table(int, bool)) will be parsed as Procedure_Call. The Type_Instantiation struct should probably contain more information about the type.
//             type_inst.expression = parse(parser, parent);
//         } else {
//             // NOTE: This code is for cases like this:
//             // 1. a: int = 5;
//             // 2. a: int: 5;
//             // We have to gather all tokens until ':', "=" or ";" and only parse those tokens as type instantiation. If we don't do that the type instantiation will be parsed as a Binary_Operation (int = 5) or a Declaration (int: 5) and the expression field in the resulting Declaration will be set to null.
//             tokens: [..]Token;

//             while token != null &&
//                   token.kind != .DIRECTIVE &&
//                   token.kind != #char ":" &&
//                   token.kind != #char "=" &&
//                   token.kind != #char ";" &&
//                   // NOTE: ',' and ')' are for cases when we are inside proc arguments or proc returns
//                   token.kind != #char "," &&
//                   token.kind != #char "{" &&
//                   token.kind != #char ")" {
//                 array_add(*tokens, eat_token(parser.lexer));
//                 token = peek_token(parser.lexer);
//             }

//             nodes: [..]*Node;
//             parse_token_array(parser, *nodes, tokens);

//             if nodes.count > 1 || nodes.count == 0 {
//                 log_error("Expected only one expression as type. Got: %", nodes.count);
//                 return null;
//             }

//             type_inst.expression = nodes[0];

//             array_reset(*tokens);
//             array_reset(*nodes);
//         }
//     } else {
//         type_inst.expression = parse(parser, parent);
//     }

//     return type_inst;
// }

// player: Entity;
// MAX_HEALTH: int: 10;
// player: Entity = .{health=20};
parse_type_instantiation :: (parser: *Parser, ident_token: *Token, first_operator_eaten := false) -> *Declaration {
    if !first_operator_eaten eat_token(parser.lexer, #char ":");
    decl := New(Declaration);
    if ident_token {
        decl.name = ident_token.string_value;
        decl.backticked = ident_token.backticked;
    }

    notes: [..]*Note;

    if is_token(parser.lexer, #char "(") {
        decl.type_inst = parse_procedure(parser, true);
        if decl.type_inst decl.type_inst.parent = decl;
    } else {

        // Guard?
        if is_token(parser.lexer, #char "}") || is_token(parser.lexer, #char ";") {
            return decl;
        }

        parser.inside_type_inst = true;
        decl.type_inst = parse(parser, decl);
        parser.inside_type_inst = false;
        // decl.type_inst = parse_type(parser, decl);

        copy_notes :: (from: *Node, to: *[..]*Note, parent: *Declaration) {
            if !from return;

            notes_to_copy: *[..]*Note;
            if from.kind == {
                case .STRUCT;
                    notes_to_copy = *from.(*Struct).notes;
                case .ENUM;
                    notes_to_copy = *from.(*Enum).notes;
                case .UNION;
                    notes_to_copy = *from.(*Union).notes;
                case .ARRAY_TYPE;
                    copy_notes(from.(*Array_Type).element_type, to, parent);
            }

            if !notes_to_copy then return;
            for notes_to_copy.* {
                // NOTE: Only copy the notes from the end of the block because they are the ones applied to the declaration.
                if it.location.l0 != from.location.l0 {
                    it.parent = parent;
                    array_add(to, it);
                    remove it;
                }
            }
        }

        if decl.type_inst {
            copy_notes(decl.type_inst, *notes, decl);
        }

    }

    is_const := is_token(parser.lexer, #char ":");
    // decl: type_inst = exp; or decl: type_inst : exp;
    if maybe_eat_token(parser.lexer, #char "=") || maybe_eat_token(parser.lexer, #char ":") {
        decl.const = is_const;
        decl.expression = parse(parser, decl);
    }

    // decl: u8 #align 32;
    // decl := 5 #align 32;
    if maybe_eat_token(parser.lexer, t => t.kind == .DIRECTIVE && t.string_value == "align") {
        align_token := eat_token(parser.lexer, .NUMBER);
        decl.alignment = parse_int(*align_token.string_value);
    }


    if maybe_eat_token(parser.lexer, t => t.kind == .DIRECTIVE && t.string_value == "elsewhere") {
        decl.has_elsewhere = true;
        if is_token(parser.lexer, .IDENTIFIER) {
            decl.elsewhere = eat_token(parser.lexer, .IDENTIFIER).string_value;
            if is_token(parser.lexer, .STRING) {
                decl.elsewhere_alias = eat_token(parser.lexer, .STRING).string_value;
            }
        }
    }

    // NOTE: Notes in declarations are after the semicolon.
    // A named return value (`f: (a: int) -> valid: bool;`) leaves the semicolon to the statement it's in,
    // else the returns would go on through the following statements.
    if !parser.inside_proc_returns {
        maybe_eat_token(parser.lexer, #char ";");
    }

    // Notes
    if is_token(parser.lexer, .NOTE) {
        parse_notes(parser, decl, *notes);
    }

    decl.notes = notes;

    return decl;
}

// PLAYER_MAX_HP :: 120;
parse_constant_declaration :: (parser: *Parser, ident_token: *Token, first_operator_eaten := false) -> *Declaration {
    if !first_operator_eaten eat_token(parser.lexer, .CONSTANT_DECLARATION);
    decl := New(Declaration);
    if ident_token {
        decl.name = ident_token.string_value;
        decl.backticked = ident_token.backticked;
    }
    decl.const = true;
    decl.expression = parse(parser, decl);

    maybe_eat_token(parser.lexer, #char ";");

    // Notes
    if is_token(parser.lexer, .NOTE) {
        notes: [..]*Note;
        parse_notes(parser, decl, *notes);
        decl.notes = notes;
    }

    return decl;
}

a, b : int : 1, 2;

// player_position := Vec3.{10, 20, 10};
parse_declaration_and_assign :: (parser: *Parser, ident_token: *Token, first_operator_eaten := false) -> *Declaration {
    if !first_operator_eaten eat_token(parser.lexer, .DECLARATION_AND_ASSIGN);
    decl := New(Declaration);
    if ident_token {
        decl.name = ident_token.string_value;
        decl.backticked = ident_token.backticked;
    }
    decl.expression = parse(parser, decl);

    maybe_eat_token(parser.lexer, #char ";");

    // Notes
    if is_token(parser.lexer, .NOTE) {
        notes: [..]*Note;
        parse_notes(parser, decl, *notes);
        decl.notes = notes;
    }

    return decl;
}

parse_procedure_returns :: (parser: *Parser, parent: *Node) -> [..]*Return_Value, bool {
    starts_with_bracket := maybe_eat_token(parser.lexer, #char "(");
    returns: [..]*Return_Value;

    inside_proc_returns_before := parser.inside_proc_returns;
    parser.inside_proc_returns = true;

    is_returns_end_token :: (token: *Token) -> bool {
        if token.kind == #char ";" return true;
        if token.kind == #char ")" return true;
        if token.kind == #char "{" return true;
        if token.kind == #char "=" return true;
        if token.kind == .DIRECTIVE return true;
        return false;
    }

    while !end(parser.lexer) && !is_token(parser.lexer, is_returns_end_token) {
        if maybe_eat_token(parser.lexer, #char ",") continue;

        expression := parse(parser, parent);
        if !expression continue;

        return_value := New(Return_Value);
        return_value.parent = parent;
        return_value.expression = expression;
        expression.parent = return_value;

        if is_token(parser.lexer, t => t.kind == .DIRECTIVE && t.string_value == "must") {
            eat_token(parser.lexer, .DIRECTIVE);
            return_value.must = true;
        }

        array_add(*returns, return_value);

        // If we are inside procedure args we take only one return if we are not in parentheses.
        if !starts_with_bracket && parser.inside_proc_args {
            break;
        }
    }

    if starts_with_bracket maybe_eat_token(parser.lexer, #char ")");

    parser.inside_proc_returns = inside_proc_returns_before;

    return returns, starts_with_bracket;
}

parse_procedure :: (parser: *Parser, force_procedure := false) -> *Node {
    header_location: Node.Location;
    set_start_location(parser, *header_location, peek_token(parser.lexer));

    // @TODO: This is kinda hack... Maybe do this in some other better way!
    inside_proc_args_was_already_set := parser.inside_proc_args;
    if !inside_proc_args_was_already_set {
        parser.inside_proc_args = true;
    }

    members := delimited(parser, #char "(", #char ")", #char ",", *DUMMY_PARENT_NODE); // @TODO: Parent hack!?

    if !inside_proc_args_was_already_set {
        parser.inside_proc_args = false;
    }

    // Probably @InComplete
    is_procedure_args :: (kind: Node.Kind) -> bool {
        if kind == .DECLARATION return true;
        if kind == .USING return true;
        if kind == .POLYMORPHIC_CONSTANT return true;
        if kind == .COMMENT return true;
        if kind == .DIRECTIVE_DISCARD return true;
        // ...

        return false;
    }

    // Quick lambda: (a, b) => a + b, also without arguments () => x.
    if !force_procedure && is_token(parser.lexer, .QUICK_LAMBDA) && (members.count == 0 || !is_procedure_args(members[0].kind)) {
        return parse_quick_lambda(parser, members);
    }

    // @TODO: this is kinda messy? We probably want to do this in some other way...
    if !force_procedure && members.count > 0 && !is_procedure_args(members[0].kind) {

        // Comma Separated Expression @TODO: maybe move this somewhere else?
        comma_separated_expression := New(Comma_Separated_Expression);
        comma_separated_expression.surrounded_with_parens = true;
        comma_separated_expression.location = header_location;
        set_end_location(parser, *comma_separated_expression.location, peek_token(parser.lexer, -1));

        comma_separated_expression.members = members;
        for comma_separated_expression.members it.parent = comma_separated_expression;

        return parse_postfix_operators(parser, comma_separated_expression);
    }

    proc := New(Procedure);

    proc.location = header_location;
    proc.arguments = members;
    for proc.arguments it.parent = proc;

    // returns
    if maybe_eat_token(parser.lexer, .ARROW_RIGHT) {
        returns, surrounded_with_parens := parse_procedure_returns(parser, proc);
        // If the last return value is must all the returns must be consumed.
        if returns.count > 0 && returns[returns.count-1].must {
            proc.flags |= .MUST_CONSUME_ALL_RETURNS;
        }

        proc.returns_surrounded_with_parens = surrounded_with_parens;
        proc.returns = returns;
    }

    set_end_location(parser, *header_location, peek_token(parser.lexer, -1));
    proc.header_location = header_location;

    parse_proc_directive :: (parser: *Parser, proc: *Procedure) {
        directive := eat_token(parser.lexer, .DIRECTIVE);

        if directive.string_value == {
            case "expand";
                proc.flags |= .MACRO;
            case "no_context";
                proc.flags |= .NO_CONTEXT;
            case "dump";
                proc.flags |= .DEBUG_DUMP;
            case "cpp_method";
                proc.flags |= .CPP_METHOD;
            case "cpp_return_type_is_non_pod";
                proc.flags |= .CPP_RETURN_TYPE_IS_NON_POD;
            case "no_debug";
                proc.flags |= .NO_DEBUG;
            case "c_call";
                proc.flags |= .NO_CONTEXT;
                proc.flags |= .C_CALL;
            case "intrinsic";
                proc.flags |= .INTRINSIC;
                if is_token(parser.lexer, .IDENTIFIER) {
                    proc.intrinsic = eat_token(parser.lexer, .IDENTIFIER).string_value;
                } else if is_token(parser.lexer, .STRING) {
                    proc.intrinsic = eat_token(parser.lexer, .STRING).string_value;
                    proc.intrinsic_is_string = true;
                }

            case "compiler";
                proc.flags |= .COMPILER;
            case "elsewhere";
                proc.flags |= .ELSEWHERE;
                library_token := eat_token(parser.lexer, .IDENTIFIER);
                proc.elsewhere = library_token.string_value;
                proc.elsewhere_library = parse_identifier(parser, library_token);
                proc.elsewhere_library.parent = proc;
                if is_token(parser.lexer, .STRING) {
                    proc.elsewhere_alias = eat_token(parser.lexer, .STRING).string_value;
                }
            case "foreign";
                proc.flags |= .FOREIGN;

                if is_token(parser.lexer, .IDENTIFIER) {
                    library_token := eat_token(parser.lexer, .IDENTIFIER);
                    proc.foreign_lib = library_token.string_value;
                    proc.foreign_library = parse_identifier(parser, library_token);
                    proc.foreign_library.parent = proc;

                    if is_token(parser.lexer, .STRING) {
                        proc.foreign_alias = eat_token(parser.lexer, .STRING).string_value;
                    }
                }

            case "no_call";
                proc.flags |= .NO_CALL;
            case "deprecated";
                proc.flags |= .DEPRECATED;
                if is_token(parser.lexer, .STRING) {
                    proc.deprecated_note = eat_token(parser.lexer, .STRING).string_value;
                }
            case "no_alias";
                proc.flags |= .NO_ALIAS;
            case "runtime_support";
                proc.flags |= .RUNTIME_SUPPORT;
            case "symmetric"; // @TODO: this is only needed for Operator Overload
                proc.flags |= .SYMMETRIC;
            case "modify";
                proc.modify_block = parse_block(parser);
                proc.modify_block.parent = proc;
            case "no_abc";
                proc.flags |= .NO_ABC;
            case "no_aoc";
                proc.flags |= .NO_AOC;
        }

        if is_token(parser.lexer, .DIRECTIVE) {
            parse_proc_directive(parser, proc);
        }
    }

    // Directives
    if is_token(parser.lexer, .DIRECTIVE) {
        parse_proc_directive(parser, proc);
    }

    // Body
    if is_token(parser.lexer, #char "{") {
        proc.body = parse_block(parser);
        proc.body.parent = proc;
    }

    // Notes
    if is_token(parser.lexer, .NOTE) {
        notes: [..] * Note;
        parse_notes(parser, proc, *notes);
        proc.notes = notes;
    }

    set_end_location(parser, proc, peek_token(parser.lexer, -1));
    return proc;
}

parse_quick_lambda :: (parser: *Parser, arguments: []*Node) -> *Quick_Lambda {
    quick_lambda := New(Quick_Lambda);
    quick_lambda.arguments = arguments;
    for quick_lambda.arguments {
        it.parent = quick_lambda;
        parser.node_visit(it, parser.user_data);
    }

    eat_token(parser.lexer, .QUICK_LAMBDA);
    quick_lambda._return = parse(parser, quick_lambda);

    return quick_lambda;
}

parse_struct :: (parser: *Parser) -> *Struct {
    _struct := New(Struct);

    eat_token(parser.lexer, .KEYWORD_STRUCT);

    if is_token(parser.lexer, #char "(") {
        saved_inside_proc_args := parser.inside_proc_args;
        parser.inside_proc_args = true;
        _struct.polymorphic_arguments = delimited(parser, #char "(", #char ")", #char ",", _struct);
        parser.inside_proc_args = saved_inside_proc_args;
    }

    parse_struct_directive :: (parser: *Parser, _struct: *Struct) {
        directive := eat_token(parser.lexer, .DIRECTIVE);

        if directive.string_value == {
            case "modify";
                _struct.modify_block = parse_block(parser);
                _struct.modify_block.parent = _struct;
            case "type_info_no_size_complaint";
                _struct.flags |= .TYPE_INFO_NO_SIZE_COMPLAINT;
            case "type_info_procedures_are_void_pointers";
                _struct.flags |= .TYPE_INFO_PROCEDURES_ARE_VOID_POINTERS;
            case "type_info_none";
                _struct.flags |= .TYPE_INFO_NONE;
        }

        if is_token(parser.lexer, .DIRECTIVE) {
            parse_struct_directive(parser, _struct);
        }
    }

    notes: [..]*Note;

    if is_token(parser.lexer, .NOTE) {
        parse_notes(parser, _struct, *notes);
    }

    // Directives
    if is_token(parser.lexer, .DIRECTIVE) {
        parse_struct_directive(parser, _struct);
    }

    if is_token(parser.lexer, .NOTE) {
        parse_notes(parser, _struct, *notes);
    }

    if is_token(parser.lexer, #char "{") {
        saved_inside_type_inst := parser.inside_type_inst;
        parser.inside_type_inst = false;
        _struct.block = parse_block(parser);
        _struct.block.parent = _struct;
        parser.inside_type_inst = saved_inside_type_inst;
    } else {
        token := peek_token(parser.lexer);
        if token {
            log_error("Exprected struct body! %:%:%", parser.lexer.file, token.l0, token.c0);
        } else {
            log_error("Exprected struct body! (token is null)");
        }
    }

    if is_token(parser.lexer, token => token.kind == .DIRECTIVE && token.string_value == "no_padding") {
        eat_token(parser.lexer, .DIRECTIVE);
        _struct.flags |= .NO_PADDING;
    }

    if is_token(parser.lexer, .NOTE) {
        parse_notes(parser, _struct, *notes);
    }

    _struct.notes = notes;

    return _struct;
}

// union {}
parse_union :: (parser: *Parser) -> *Union {
    _union := New(Union);

    eat_token(parser.lexer, .KEYWORD_UNION);

    if is_token(parser.lexer, #char "(") {
        saved_inside_proc_args := parser.inside_proc_args;
        parser.inside_proc_args = true;
        _union.polymorphic_arguments = delimited(parser, #char "(", #char ")", #char ",", _union);
        parser.inside_proc_args = saved_inside_proc_args;
    }

    notes: [..] *Note;
    if is_token(parser.lexer, .NOTE) {
        parse_notes(parser, _union, *notes);
    }

    // Tagged Union tag
    if is_token(parser.lexer, .IDENTIFIER) || is_token(parser.lexer, .KEYWORD_ENUM) {
        _union.tag = parse(parser, _union);
    }

    if is_token(parser.lexer, #char "{") {
        saved_inside_type_inst := parser.inside_type_inst;
        parser.inside_type_inst = false;

        // NOTE: The block parsing here is done manually instead of calling parse_block because the union block can contain the tagged union bindings (.TYPE ,, value: int;). Instead of adding special handling  of ',,' inside other parsing procedures we just do it here.
        block := New(Block);
        block_nodes: [..]*Node;
        set_start_location(parser, block, peek_token(parser.lexer));

        eat_token(parser.lexer, #char "{");

        while !end(parser.lexer) {
            if is_token(parser.lexer, #char "}") break;

            node := parse(parser, block);
            if node == null continue;

            if maybe_eat_token(parser.lexer, .DOUBLE_COMMA) {
                binding := New(Tagged_Union_Binding);
                node.parent = binding;
                binding.parent = block;
                binding.tag = node;
                binding.member = parse(parser, binding);
                set_start_location(parser, binding, binding.tag);
                set_end_location(parser, binding, binding.member);
                array_add(*block_nodes, binding);
            } else {
                array_add(*block_nodes, node);
            }

            if is_token(parser.lexer, #char "}") break;
        }

        maybe_eat_token(parser.lexer, #char "}");
        set_end_location(parser, block, peek_token(parser.lexer, -1));
        parser.node_visit(block, parser.user_data);

        block.members = block_nodes;
        _union.block = block;

        _union.block.parent = _union;
        parser.inside_type_inst = saved_inside_type_inst;
    } else {
        token := peek_token(parser.lexer);
        if token {
            log_error("Exprected union body! %:%:%", parser.lexer.file, token.l0, token.c0);
        } else {
            log_error("Exprected union body! (token is null)");
        }
    }

    if is_token(parser.lexer, .NOTE) {
        parse_notes(parser, _union, *notes);
    }

    _union.notes = notes;

    return _union;
}

// enum {}
parse_enum :: (parser: *Parser, is_enum_flags: bool) -> *Enum {
    _enum := New(Enum);
    _enum.is_enum_flags = is_enum_flags;

    eat_token(parser.lexer, ifx is_enum_flags then Token.Kind.KEYWORD_ENUM_FLAGS else .KEYWORD_ENUM);

    notes: [..] *Note;

    if is_token(parser.lexer, .NOTE) {
        parse_notes(parser, _enum, *notes);
    }

    // Type specifier
    if is_token(parser.lexer, .IDENTIFIER) {
        _enum.type = parse(parser, _enum);
    }

    if is_token(parser.lexer, .NOTE) {
        parse_notes(parser, _enum, *notes);
    }

    // #specified and #complete, in any order.
    while is_token(parser.lexer, token => token.kind == .DIRECTIVE && (token.string_value == "specified" || token.string_value == "complete")) {
        if eat_token(parser.lexer, .DIRECTIVE).string_value == "specified" {
            _enum.specified = true;
        }
    }

    // Body
    if is_token(parser.lexer, #char "{") {
        _enum.block = parse_block(parser);
        _enum.block.parent = _enum;
    } else {
        token := peek_token(parser.lexer);
        if token {
            log_error("Exprected enum body! %:%:%", parser.lexer.file, token.l0, token.c0);
        } else {
            log_error("Exprected enum body! (token is null)");
        }
    }

    if is_token(parser.lexer, .NOTE) {
        parse_notes(parser, _enum, *notes);
    }

    _enum.notes = notes;

    return _enum;
}

parse_block_or_dotless_struct_literal :: (parser: *Parser, parent: *Node) -> *Node {
    if parent && (
           parent.kind == .BINARY_OPERATION
        || parent.kind == .RETURN
        || parent.kind == .LITERAL
        || parent.kind == .PROCEDURE_CALL
        || parent.kind == .DECLARATION && (!parent.(*Declaration).const || parent.(*Declaration).type_inst)
        || parent.kind == .IF && parent.(*If).if_kind == .IFX && parent.(*If).then_keyword_used && !braces_contain_statements(parser.lexer)
    ) {
        eat_token(parser.lexer, #char "{");

        literal := New(Literal);
        literal.value_type = .STRUCT;
        literal.values.struct_literal_info.body = parse_until(parser, token => token.kind == #char "}", #char ",", parent=literal);
        eat_token(parser.lexer, #char "}");

        // Binary operation
        if is_operator(peek_token(parser.lexer)) {
            return parse_binary_operation(parser, literal);
        }

        return literal;
    }

    return parse_block(parser, false);
}

braces_contain_statements :: (lexer: *Lexer) -> bool {
    index := top_level_token(lexer, token => token.kind == #char ";");
    return index >= 0 && lexer.tokens[index].kind == #char ";";
}

top_level_token :: (lexer: *Lexer, matches: (token: *Token) -> bool) -> int {
    depth := 0;
    for index: lexer.cursor..lexer.tokens.count-1 {
        token := *lexer.tokens[index];
        if token.kind == {
            case #char "{"; #through;
            case #char "("; #through;
            case #char "["; #through;
            case .BEGIN_STRUCT_LITERAL; #through;
            case .BEGIN_ARRAY_LITERAL;
                depth += 1;

            case #char "}"; #through;
            case #char ")"; #through;
            case #char "]";
                depth -= 1;
                if depth <= 0 {
                    return index;
                }

            case;
                if depth == 1 && matches(token) {
                    return index;
                }
        }
    }

    return -1;
}

is_dotless_array_literal :: (lexer: *Lexer) -> bool {
    if is_token(lexer, .DOUBLE_DOT, 1) && is_token(lexer, #char "]", 2) {
        return false;
    }

    index := top_level_token(lexer, token => token.kind == #char "," || token.kind == #char ";");
    if index < 0 {
        return false;
    }

    kind := lexer.tokens[index].kind;
    if kind == #char "," {
        return true;
    }

    if kind != #char "]" {
        return false;
    }

    next := index + 1;
    if next >= lexer.tokens.count {
        return true;
    }

    // [x] { ... } is not valid (the compiler wants a type after [x]) but no type starts with "{" so we keep the block for the enclosing if / for / while...
    if lexer.tokens[next].kind == #char "{" {
        lexer.has_syntax_errors = true;
        return true;
    }

    return !starts_expression(lexer.tokens[next].kind);
}

starts_expression :: (kind: Token.Kind) -> bool {
    if kind == {
        case .IDENTIFIER; #through;
        case .NUMBER; #through;
        case .STRING; #through;
        case .DIRECTIVE; #through;
        case .BEGIN_STRUCT_LITERAL; #through;
        case .BEGIN_ARRAY_LITERAL; #through;
        case #char "("; #through;
        case #char "["; #through;
        case #char "{"; #through;
        case #char "$"; #through;
        case #char "+"; #through;
        case #char "-"; #through;
        case #char "."; #through;
        case #char "*"; #through;
        case #char "!"; #through;
        case #char "~"; #through;
        case .DOUBLE_DOT; #through;
        case .LEFT_SHIFT; #through;
        case .PREFIX_DEREFERENCE; #through;
        case .KEYWORD_STRUCT; #through;
        case .KEYWORD_UNION; #through;
        case .KEYWORD_ENUM; #through;
        case .KEYWORD_ENUM_FLAGS; #through;
        case .KEYWORD_INTERFACE; #through;
        case .KEYWORD_IFX; #through;
        case .KEYWORD_CAST; #through;
        case .KEYWORD_AUTO_CAST; #through;
        case .KEYWORD_INLINE; #through;
        case .KEYWORD_NO_INLINE; #through;
        case .KEYWORD_TRUE; #through;
        case .KEYWORD_FALSE;
            return true;
    }

    return false;
}

// {}
parse_block :: (parser: *Parser, call_node_visit := true, no_aoc := false) -> *Block {
    block := New(Block);
    block.no_aoc = no_aoc;
    set_start_location(parser, block, peek_token(parser.lexer));
    block.members = delimited(parser, #char "{", #char "}", parent=block);
    set_end_location(parser, block, peek_token(parser.lexer, -1));

    if call_node_visit parser.node_visit(block, parser.user_data);

    return block;
}

// print()
parse_procedure_call :: (parser: *Parser, procedure: *Node) -> *Node {
    proc_call := New(Procedure_Call);
    proc_call.procedure = procedure;
    procedure.parent = proc_call;
    parser.node_visit(proc_call.procedure, parser.user_data);

    set_start_location(parser, proc_call, procedure);

    if procedure.kind == .IDENTIFIER {
        proc_call.backticked = (cast(*Identifier)procedure).backticked;
    }

    parser.inside_proc_call = true;
    eat_token(parser.lexer, #char "(");

    saved_inside_type_inst := parser.inside_type_inst;
    parser.inside_type_inst = false;

    proc_call.arguments = parse_until(parser, token => token.kind == #char ")" || token.kind == .DOUBLE_COMMA, #char ",", proc_call);

    parser.inside_type_inst = saved_inside_type_inst;

    end_token := peek_token(parser.lexer);
    if end_token && end_token.kind == .DOUBLE_COMMA {
        eat_token(parser.lexer, .DOUBLE_COMMA);
        proc_call.context_changes = parse_until(parser, token => token.kind == #char ")", #char ",", proc_call);
    }

    eat_token(parser.lexer, #char ")");
    parser.inside_proc_call = false;

    // NOTE: We're setting the proc_call location here just in case we go into one of the ifs below.
    // If we go there without setting the location the location will remain set to 0 because we'll return a different node to the caller and the code in the 'parse' fucntion will set the location for that new node.
    set_end_location(parser, proc_call, peek_token(parser.lexer, -1));

    return parse_postfix_operators(parser, proc_call, binary = !parser.inside_type_inst);
}

// #run
parse_directive :: (parser: *Parser) -> *Node {
    directive_token := eat_token(parser.lexer, .DIRECTIVE);

    if directive_token.string_value == {
        case "import";              return parse_directive_import(parser);
        case "load";                return parse_directive_load(parser);
        case "run";                 return parse_directive_run(parser);
        case "as";                  return parse_directive_as(parser);
        case "place";               return parse_directive_place(parser);
        case "overlay";             return parse_directive_overlay(parser);
        case "type";                return parse_directive_type(parser);
        case "code";                return parse_directive_code(parser);
        case "char";                return parse_directive_char(parser);
        case "add_context";         return parse_directive_add_context(parser);
        case "assert";              return parse_directive_assert(parser);
        case "bake_arguments";      return parse_directive_bake_arguments(parser);
        case "bake_constants";      return parse_directive_bake_constants(parser);
        case "bytes";               return parse_directive_bytes(parser);
        case "no_reset";            return parse_directive_no_reset(parser);
        case "insert";              return parse_directive_insert(parser);
        case "location";            return parse_directive_location(parser);
        case "module_parameters";   return parse_directive_module_parameters(parser);
        case "placeholder";         return parse_directive_placeholder(parser);
        case "procedure_of_call";   return parse_directive_procedure_of_call(parser);
        case "procedure_name";      return parse_directive_procedure_name(parser);
        case "program_export";      return parse_directive_program_export(parser);
        case "this";                return parse_directive_this(parser);
        case "poke_name";           return parse_directive_poke_name(parser);
        case "dynamic_specialize";  return parse_directive_dynamic_specialize(parser);
        case "caller_code";         return parse_directive_caller_code(parser);
        case "caller_location";     return parse_directive_caller_location(parser);
        case "file";                return parse_directive_file(parser);
        case "filepath";            return parse_directive_filepath(parser);
        case "line";                return parse_directive_line(parser);
        case "through";             return parse_directive_through(parser);
        case "exists";              return parse_directive_exists(parser);
        case "Context";             return parse_directive_context(parser);
        case "compile_time";        return parse_directive_compile_time(parser);
        case "discard";             return parse_directive_discard(parser);
        case "string";              return parse_directive_string(parser);

        case "library";             return parse_directive_library(parser, false);
        case "system_library";      return parse_directive_library(parser, true);

        case "scope_export";        return parse_directive_set_scope(parser, .EXPORT);
        case "scope_file";          return parse_directive_set_scope(parser, .FILE);
        case "scope_module";        return parse_directive_set_scope(parser, .MODULE);

        case "scope_current";       return parse_directive_get_scope(parser, .CURRENT);
        case "scope_ident";         return parse_directive_get_scope(parser, .IDENT);
        case "scope_arguments";     return parse_directive_get_scope(parser, .ARGUMENTS);
        case "scope_returns";       return parse_directive_get_scope(parser, .RETURNS);
        case "scope_constants";     return parse_directive_get_scope(parser, .CONSTANTS);
        case "scope_body";          return parse_directive_get_scope(parser, .BODY);
        case "scope_parent";        return parse_directive_get_scope(parser, .PARENT);
        case "scope_caller";        return parse_directive_get_scope(parser, .CALLER);
        case "scope_make";          return parse_directive_get_scope(parser, .MAKE);
        case "scope_bind";          return parse_directive_bind_scope(parser);

        case "asm";                 return parse_inline_assembly(parser);
        case "if";                  return parse_if(parser, .IF, true);
        case "ifx";                 return parse_if(parser, .IFX, true);

        case "no_aoc";              if is_token(parser.lexer, #char "{") return parse_block(parser, no_aoc=true);
    }

    // @TODO: Unknown directive?
    log_error("Unknown directive #% (%:%:%)!", directive_token.string_value, parser.lexer.file, directive_token.l0, directive_token.c0);

    return null;
}

parse_directive_string :: (parser: *Parser) -> *Directive_String {
    directive_string := New(Directive_String);

    while maybe_eat_token(parser.lexer, #char ",") {
        if maybe_eat_token(parser.lexer, token => token.kind == .IDENTIFIER && token.string_value == "cr") {
            directive_string.cr = true;
        }

        if maybe_eat_token(parser.lexer, token => token.kind == .IDENTIFIER && token.string_value == "\\%") {
            directive_string.escape_percent = true;
        }
    }

    identifier: *Token;
    if is_token(parser.lexer, token => token.kind == .IDENTIFIER || is_keyword(token.kind)) {
        identifier = eat_token(parser.lexer);
    } else {
        identifier = eat_token(parser.lexer, .IDENTIFIER); // Reports the syntax error.
    }
    if !identifier {
        log_error("Exprected identifier after #string");
        return null;
    }
    directive_string.identifier = identifier.string_value;

    value := eat_token(parser.lexer, .STRING);
    if !value {
        log_error("Expected string token after here string indentifier");
        return null;
    }
    directive_string.string_value = value.string_value;

    return directive_string;
}

parse_directive_run :: (parser: *Parser) -> *Directive_Run {
    directive_run := New(Directive_Run);

    while maybe_eat_token(parser.lexer, #char ",") {
        if maybe_eat_token(parser.lexer, token => token.kind == .IDENTIFIER && token.string_value == "stallable") {
            directive_run.stallable = true;
        }

        if maybe_eat_token(parser.lexer, token => token.kind == .IDENTIFIER && token.string_value == "host") {
            directive_run.host = true;
        }
    }

    // if maybe_eat_token(parser.lexer, #char ",")
    //     && is_token(parser.lexer, token => token.kind == .IDENTIFIER && token.string_value == "stallable") {
    //     eat_token(parser.lexer, .IDENTIFIER);

    //     directive_run.stallable = true;
    // }

    if maybe_eat_token(parser.lexer, .ARROW_RIGHT) {
        returns, surrounded_with_parens := parse_procedure_returns(parser, directive_run);
        directive_run.returns = returns;
        directive_run.returns_surrounded_with_parens = surrounded_with_parens;
    }

    saved_inside_type_inst := parser.inside_type_inst;
    parser.inside_type_inst = false;
    directive_run.expression = parse(parser, directive_run);
    parser.inside_type_inst = saved_inside_type_inst;

    return directive_run;
}

parse_directive_char :: (parser: *Parser) -> *Directive_Char {
    directive_char := New(Directive_Char);
    directive_char.string_literal = parse(parser, directive_char);
    return directive_char;
}

parse_directive_code :: (parser: *Parser) -> *Directive_Code {
    directive_code := New(Directive_Code);

    if maybe_eat_token(parser.lexer, #char ",") {

        if is_token(parser.lexer, token => token.kind == .IDENTIFIER && token.string_value == "typed") {
            eat_token(parser.lexer, .IDENTIFIER);
            directive_code.typed = true;
        }

        if is_token(parser.lexer, token => token.kind == .IDENTIFIER && token.string_value == "null") {
            eat_token(parser.lexer, .IDENTIFIER);
            directive_code._null = true;
        }

    }

    if !directive_code._null {
        if is_token(parser.lexer, .KEYWORD_RETURN) && parser.inside_proc_call {
            directive_code.expression = parse_return(parser, true);
            directive_code.expression.parent = directive_code;
        } else {
            directive_code.expression = parse(parser, directive_code);
        }
    }

    return directive_code;
}

parse_directive_as :: (parser: *Parser) -> *Directive_As {
    directive_as := New(Directive_As);
    directive_as.expression = parse(parser, directive_as);
    return directive_as;
}

parse_directive_add_context :: (parser: *Parser) -> *Directive_Add_Context {
    directive_add_context := New(Directive_Add_Context);
    directive_add_context.expression = parse(parser, directive_add_context);
    return directive_add_context;
}

parse_directive_import :: (parser: *Parser) -> *Directive_Import {
    directive_import := New(Directive_Import);

    if maybe_eat_token(parser.lexer, #char ",") {
        ok, modifier_token := maybe_eat_token(parser.lexer, t => t.kind == .IDENTIFIER);
        if ok {

            if modifier_token.string_value == {
                case "file"; directive_import.import_kind = .FILE;
                case "dir"; directive_import.import_kind = .DIR;
                case "string"; directive_import.import_kind = .STRING;
            }

        }

    }

    directive_import.module = eat_token(parser.lexer, .STRING).string_value;

    if is_token(parser.lexer, #char "(") {
        directive_import.module_parameters = delimited_arguments(parser, directive_import);
    }

    if is_token(parser.lexer, #char "(") {
        directive_import.program_parameters = delimited_arguments(parser, directive_import);
    }

    return directive_import;
}

parse_directive_load :: (parser: *Parser) -> *Directive_Load {
    directive_load := New(Directive_Load);
    directive_load.file = eat_token(parser.lexer, .STRING).string_value;
    return directive_load;
}

parse_directive_place :: (parser: *Parser) -> *Directive_Place {
    directive_place := New(Directive_Place);
    directive_place.expression = parse(parser, directive_place);
    return directive_place;
}

parse_directive_overlay :: (parser: *Parser) -> *Directive_Overlay {
    directive_overlay := New(Directive_Overlay);

    if maybe_eat_token(parser.lexer, #char "(") {
        if !is_token(parser.lexer, #char ")") {
            directive_overlay.field = parse(parser, directive_overlay);
        }

        maybe_eat_token(parser.lexer, #char ")");
    }

    directive_overlay.expression = parse(parser, directive_overlay);

    return directive_overlay;
}

parse_directive_type :: (parser: *Parser) -> *Directive_Type {
    directive_type := New(Directive_Type);

    if maybe_eat_token(parser.lexer, #char ",") {

        if is_token(parser.lexer, char  => char.kind == .IDENTIFIER && char.string_value == "isa") {
            eat_token(parser.lexer, .IDENTIFIER);
            directive_type.isa = true;
        }

        if is_token(parser.lexer, char  => char.kind == .IDENTIFIER && char.string_value == "distinct") {
            eat_token(parser.lexer, .IDENTIFIER);
            directive_type.distinct = true;
        }

    }

    if is_token(parser.lexer, #char "(") {
        directive_type.expression = parse_procedure(parser, true);
        if directive_type.expression directive_type.expression.parent = directive_type;
    } else {
        directive_type.expression = parse(parser, directive_type);
    }

    return directive_type;
}

parse_directive_assert :: (parser: *Parser) -> *Directive_Assert {
    directive_assert := New(Directive_Assert);

    directive_assert.condition = parse(parser, directive_assert);

    if is_token(parser.lexer, .STRING) {
        message_token := eat_token(parser.lexer, .STRING);
        directive_assert.message = message_token.string_value;
    }

    return directive_assert;
}

parse_directive_bake_arguments :: (parser: *Parser) -> *Directive_Bake_Arguments {
    directive_bake_arguments := New(Directive_Bake_Arguments);
    directive_bake_arguments.expression = parse(parser, directive_bake_arguments);

    return directive_bake_arguments;
}

parse_directive_bake_constants :: (parser: *Parser) -> *Directive_Bake_Constants {
    directive_bake_constants := New(Directive_Bake_Constants);
    directive_bake_constants.expression = parse(parser, directive_bake_constants);

    return directive_bake_constants;
}

parse_directive_bytes :: (parser: *Parser) -> *Directive_Bytes {
    directive_bytes := New(Directive_Bytes);
    directive_bytes.expression = parse(parser, directive_bytes);

    return directive_bytes;
}

parse_directive_library :: (parser: *Parser, system: bool) -> *Directive_Library {
    directive_library := New(Directive_Library);
    directive_library.system = system;

    while maybe_eat_token(parser.lexer, #char ",") {
        if maybe_eat_token(parser.lexer, token => token.string_value == "no_static_library") {
            directive_library.no_static_library = true;
        }

        if maybe_eat_token(parser.lexer, token => token.string_value == "link_always") {
            directive_library.link_always = true;
        }

        if maybe_eat_token(parser.lexer, token => token.string_value == "system") {
            directive_library.system = true;
        }

        if maybe_eat_token(parser.lexer, token => token.string_value == "no_dll") {
            directive_library.no_dll = true;
        }
    }

    if is_token(parser.lexer, .STRING) {
        name_token := eat_token(parser.lexer, .STRING);
        directive_library.name = name_token.string_value;
    }

    return directive_library;
}

parse_directive_no_reset :: (parser: *Parser) -> *Directive_No_Reset {
    directive_no_reset := New(Directive_No_Reset);
    directive_no_reset.expression = parse(parser, directive_no_reset);

    return directive_no_reset;
}

parse_directive_insert :: (parser: *Parser) -> *Directive_Insert {
    directive_insert := New(Directive_Insert);

    if maybe_eat_token(parser.lexer, #char ",")
    && maybe_eat_token(parser.lexer, token => token.string_value == "scope") {
        directive_insert.scoped = true;

        maybe_eat_token(parser.lexer, #char "(");

        if !is_token(parser.lexer, #char ")") {
            directive_insert.scope = parse(parser, directive_insert);
        }

        maybe_eat_token(parser.lexer, #char ")");
    }

    if maybe_eat_token(parser.lexer, #char "(") {
        while !end(parser.lexer) && !is_token(parser.lexer, #char ")") {
            if maybe_eat_token(parser.lexer, .KEYWORD_BREAK) {
                eat_token(parser.lexer, #char "=");
                directive_insert.for_expansion_break = parse(parser, directive_insert);
            } else if maybe_eat_token(parser.lexer, .KEYWORD_CONTINUE) {
                eat_token(parser.lexer, #char "=");
                directive_insert.for_expansion_continue = parse(parser, directive_insert);
            } else if maybe_eat_token(parser.lexer, .KEYWORD_REMOVE) {
                eat_token(parser.lexer, #char "=");
                directive_insert.for_expansion_remove = parse(parser, directive_insert);
            } else if !maybe_eat_token(parser.lexer, #char ",") {
                // Unexpected token (e.g. `#insert(x)`), skip it so we always make progress and never loop forever.
                eat_token(parser.lexer);
            }
        }
        maybe_eat_token(parser.lexer, #char ")");
    }

    if maybe_eat_token(parser.lexer, .ARROW_RIGHT) {
        insert_type_ident := eat_token(parser.lexer, .IDENTIFIER);

        if insert_type_ident.string_value == {
            case "string"; directive_insert.type   = .STRING;
            case "Code"; directive_insert.type     = .CODE;
        }

    }

    saved_inside_type_inst := parser.inside_type_inst;
    parser.inside_type_inst = false;
    directive_insert.expression = parse(parser, directive_insert);
    parser.inside_type_inst = saved_inside_type_inst;

    return directive_insert;
}

parse_directive_location :: (parser: *Parser) -> *Node {
    directive_location := New(Directive_Location);

    if maybe_eat_token(parser.lexer, #char "(") {

        if !is_token(parser.lexer, #char ")") {
            directive_location.expression = parse(parser, directive_location);
        }

        eat_token(parser.lexer, #char ")");
    }


    if is_token(parser.lexer, #char ".") {
        return parse_postfix(parser, directive_location);
    }

    return directive_location;
}

parse_directive_module_parameters :: (parser: *Parser) -> *Directive_Module_Parameters {
    directive_module_parameters := New(Directive_Module_Parameters);

    if is_token(parser.lexer, #char "(") {
        directive_module_parameters.has_module_parameters = true;
        directive_module_parameters.module_parameters = delimited_arguments(parser, directive_module_parameters);
    }

    if is_token(parser.lexer, #char "(") {
        directive_module_parameters.has_program_parameters = true;
        directive_module_parameters.program_parameters = delimited_arguments(parser, directive_module_parameters);
    }

    if is_token(parser.lexer, #char "{") {
        directive_module_parameters.body = parse(parser, directive_module_parameters);
    }

    return directive_module_parameters;
}

parse_directive_placeholder :: (parser: *Parser) -> *Directive_Placeholder {
    directive_placeholder := New(Directive_Placeholder);
    directive_placeholder.expression = parse(parser, directive_placeholder);
    return directive_placeholder;
}

parse_directive_procedure_of_call :: (parser: *Parser) -> *Directive_Procedure_Of_Call {
    directive_procedure_of_call := New(Directive_Procedure_Of_Call);
    directive_procedure_of_call.expression = parse(parser, directive_procedure_of_call);
    return directive_procedure_of_call;
}

parse_directive_procedure_name :: (parser: *Parser) -> *Directive_Procedure_Name {
    directive_procedure_name := New(Directive_Procedure_Name);

    if maybe_eat_token(parser.lexer, #char "(") {
        if !is_token(parser.lexer,  #char ")") {
            directive_procedure_name.expression = parse(parser, directive_procedure_name);
            maybe_eat_token(parser.lexer, #char ")");
        } else {
            eat_token(parser.lexer, #char ")");
        }
    }

    return directive_procedure_name;
}

parse_directive_program_export :: (parser: *Parser) -> *Directive_Program_Export {
    directive_program_export := New(Directive_Program_Export);

    if is_token(parser.lexer, .STRING) {
        name_token := eat_token(parser.lexer, .STRING);
        directive_program_export.exported_name = name_token.string_value;
    }

    directive_program_export.expression = parse(parser, directive_program_export);

    return directive_program_export;
}

parse_directive_this :: (parser: *Parser) -> *Directive_This {
    directive_this := New(Directive_This);

    if is_token(parser.lexer, #char "(") {
        directive_this.arguments = delimited(parser, #char "(", #char ")", #char ",", directive_this);
    }

    return directive_this;
}

parse_directive_poke_name :: (parser: *Parser) -> *Directive_Poke_Name {
    directive_poke_name := New(Directive_Poke_Name);

    if is_token(parser.lexer, .IDENTIFIER) {
        module_token := eat_token(parser.lexer, .IDENTIFIER);
        directive_poke_name.module = module_token.string_value;
    }

    if is_token(parser.lexer, .IDENTIFIER) {
        name_token := eat_token(parser.lexer, .IDENTIFIER);
        directive_poke_name.name = name_token.string_value;
    } else if is_token(parser.lexer, .KEYWORD_OPERATOR) {
        directive_poke_name.operator_overload = parse_operator_overload(parser);
    }

    return directive_poke_name;
}

parse_directive_dynamic_specialize :: (parser: *Parser) -> *Directive_Dynamic_Specialize {
    dynamic_specialize := New(Directive_Dynamic_Specialize);
    dynamic_specialize.expression = parse(parser, dynamic_specialize);
    return dynamic_specialize;
}

// @TODO: Those empty directives are kinda dumb... We could probably return then directly in parse_directive...
parse_directive_caller_code :: (parser: *Parser) -> *Directive_Caller_Code {
    return New(Directive_Caller_Code);
}

parse_directive_caller_location :: (parser: *Parser) -> *Directive_Caller_Location {
    return New(Directive_Caller_Location);
}

parse_directive_file :: (parser: *Parser) -> *Directive_File {
    return New(Directive_File);
}

parse_directive_filepath :: (parser: *Parser) -> *Directive_Filepath {
    return New(Directive_Filepath);
}

parse_directive_line :: (parser: *Parser) -> *Directive_Line {
    return New(Directive_Line);
}

parse_directive_through :: (parser: *Parser) -> *Directive_Through {
    return New(Directive_Through);
}

parse_directive_exists :: (parser: *Parser) -> *Directive_Exists {
    exists := New(Directive_Exists);

    if maybe_eat_token(parser.lexer, #char "(") {
        exists.expression = parse(parser, exists);

        if maybe_eat_token(parser.lexer, #char ",") {
            exists.wait_for = parse(parser, exists);
        }

        maybe_eat_token(parser.lexer, #char ")");
    }

    return exists;
}

parse_directive_context :: (parser: *Parser) -> *Directive_Context {
    return New(Directive_Context);
}

parse_directive_compile_time :: (parser: *Parser) -> *Directive_Compile_Time {
    return New(Directive_Compile_Time);
}

parse_directive_discard :: (parser: *Parser) -> *Directive_Discard {
    discard := New(Directive_Discard);
    discard.expression = parse(parser, discard);
    return discard;
}

// @TODO: Consider this...
// We currently wrap scoped stuff in another node but we could maybe just flag
// Directives that they are exported in some scope instead of wrapping it with new node...
parse_directive_set_scope :: (parser: *Parser, scope_kind: Directive_Set_Scope.Scope_Set_Kind) -> *Directive_Set_Scope {
    directive_set_scope := New(Directive_Set_Scope);
    directive_set_scope.scope_kind = scope_kind;

    members: [..]*Node;

    is_token_end_of_scope_directive :: (token: *Token) -> bool {
        // end of scope
        if token.kind == #char "}" return true;

        if token.kind != .DIRECTIVE return false;

        if token.string_value == "scope_export" return true;
        if token.string_value == "scope_file"   return true;
        if token.string_value == "scope_module" return true;

        return false;
    }

    while !end(parser.lexer) && !is_token(parser.lexer, is_token_end_of_scope_directive) {
        node := parse(parser, directive_set_scope);
        if !node continue; // Skip null nodes...
        array_add(*members, node);
    }

    directive_set_scope.members = members;

    return directive_set_scope;
}

parse_directive_get_scope :: (parser: *Parser, scope_kind: Directive_Get_Scope.Scope_Get_Kind) -> *Node {
    directive_get_scope := New(Directive_Get_Scope);
    directive_get_scope.scope_kind = scope_kind;

    // The directive token is already eaten. We need to set the location
    // here because the postfix operators can wrap this node.
    set_start_location(parser, directive_get_scope, peek_token(parser.lexer, -1));

    if scope_kind != .CURRENT && scope_kind != .CALLER && is_token(parser.lexer, #char "(") {
        directive_get_scope.argument = parse_scope_argument(parser, directive_get_scope);
    }

    set_end_location(parser, directive_get_scope, peek_token(parser.lexer, -1));

    return parse_postfix_operators(parser, directive_get_scope);
}

parse_directive_bind_scope :: (parser: *Parser) -> *Directive_Bind_Scope {
    directive_bind_scope := New(Directive_Bind_Scope);

    if is_token(parser.lexer, #char "(") {
        directive_bind_scope.scope = parse_scope_argument(parser, directive_bind_scope);
    }

    if is_token(parser.lexer, #char "(") {
        directive_bind_scope.idents = delimited(parser, #char "(", #char ")", #char ",", directive_bind_scope);
    }

    return directive_bind_scope;
}

// (scope) in #scope_parent(scope), #scope_bind(scope)(...), defer,scope(scope), push_context,defer_pop(scope)
parse_scope_argument :: (parser: *Parser, parent: *Node) -> *Node {
    scope: *Node;

    saved_inside_if_condition := parser.inside_if_condition;
    parser.inside_if_condition = false;

    eat_token(parser.lexer, #char "(");

    if !is_token(parser.lexer, #char ")") {
        scope = parse(parser, parent);
    }

    eat_token(parser.lexer, #char ")");

    parser.inside_if_condition = saved_inside_if_condition;

    return scope;
}

parse_identifier :: (parser: *Parser, ident_token: *Token) -> *Identifier {
    identifier := New(Identifier);
    set_start_location(parser, identifier, ident_token);
    identifier.name = ident_token.string_value;
    identifier.backticked = ident_token.backticked;
    set_end_location(parser, identifier, peek_token(parser.lexer, -1));
    return identifier;
}

parse_array_or_struct_literal :: (parser: *Parser, type: *Node) -> *Node {
    literal := New(Literal);
    if type {
        type.parent = literal;
        parser.node_visit(type, parser.user_data);
    }

    // `[` only when the caller saw a dotless array literal.
    _, array_begin_token := maybe_eat_token(parser.lexer, token => token.kind == .BEGIN_ARRAY_LITERAL || token.kind == #char "[");
    struct_begin_token: *Token;

    if array_begin_token {
        literal.value_type = .ARRAY;
        literal.values.array_literal_info = .{element_type=type};
        literal.values.array_literal_info.elements = parse_until(parser, token => token.kind == #char "]", #char ",", parent=literal);
        eat_token(parser.lexer, #char "]");
    } else {
        _, struct_begin_token = maybe_eat_token(parser.lexer, .BEGIN_STRUCT_LITERAL);

        if struct_begin_token {
            literal.value_type = .STRUCT;
            literal.values.struct_literal_info = .{type=type};
            literal.values.struct_literal_info.body = parse_until(parser, token => token.kind == #char "}", #char ",", parent=literal);
            eat_token(parser.lexer, #char "}");
        }
    }

    if type {
        set_start_location(parser, literal, type);
    } else {
        if literal.value_type == {
            case .ARRAY;
                set_start_location(parser, literal, array_begin_token);
            case .STRUCT;
                set_start_location(parser, literal, struct_begin_token);
        }
    }

    set_end_location(parser, literal, peek_token(parser.lexer, -1));

    return parse_postfix_operators(parser, literal);
}

parse_literal :: (parser: *Parser) -> *Node {
    literal := New(Literal);

    base_literal := eat_token(parser.lexer);

    if base_literal.kind == {
        case .STRING;
            literal.value_type = .STRING;
            literal._string = base_literal.string_value;
        case .KEYWORD_TRUE;
            literal.value_type = .BOOL;
            literal._bool = true;
        case .KEYWORD_FALSE;
            literal.value_type = .BOOL;
            literal._bool = false;
        case .NUMBER;
            literal._string = base_literal.string_value;
            kind := base_literal.number_kind;
            if kind == .FLOAT || kind == .HEX_FLOAT || kind == .SCIENTIFIC_FLOAT {
                literal.value_type = .FLOAT;
                literal._float = base_literal.float_value;
                literal.float64_literal = base_literal.float64_literal;
            } else {
                literal.value_type = .INT;
                literal._int = base_literal.integer_value;
            }
    }

    // Binary operation
    if is_operator(peek_token(parser.lexer)) {
        // NOTE: If we're going to parse a binary operation we need to set the 'left' side location here because the 'base_node' in 'parse' will be set to the binary operation node and the code that sets the location will skip this literal.
        set_start_location(parser, literal, base_literal);
        set_end_location(parser, literal, peek_token(parser.lexer, -1));
        return parse_binary_operation(parser, literal);
    }

    return literal;
}

parse_array_subscript :: (parser: *Parser, expression: *Node) -> *Node {
    array_subscript := New(Array_Subscript);
    array_subscript.expression = expression;
    array_subscript.expression.parent = array_subscript;
    parser.node_visit(array_subscript.expression, parser.user_data);

    set_start_location(parser, array_subscript, expression);

    eat_token(parser.lexer, #char "[");

    if !is_token(parser.lexer, #char "]") {
        saved_inside_if_condition := parser.inside_if_condition;
        parser.inside_if_condition = false;
        array_subscript.subscript = parse(parser, array_subscript);
        parser.inside_if_condition = saved_inside_if_condition;
    }

    end_token := eat_token(parser.lexer, #char "]");
    set_end_location(parser, array_subscript, end_token);

    return parse_postfix_operators(parser, array_subscript);
}

parse_postfix_operators :: (parser: *Parser, node: *Node, binary := true) -> *Node {
    if is_token(parser.lexer, #char "[") {
        return parse_array_subscript(parser, node);
    }

    if is_token(parser.lexer, #char "(") {
        return parse_procedure_call(parser, node);
    }

    if is_token(parser.lexer, .BEGIN_ARRAY_LITERAL) || is_token(parser.lexer, .BEGIN_STRUCT_LITERAL) {
        return parse_array_or_struct_literal(parser, node);
    }

    if binary && is_operator(peek_token(parser.lexer)) {
        return parse_binary_operation(parser, node);
    }

    return node;
}

parse_array_type :: (parser: *Parser) -> *Array_Type {
    array_type := New(Array_Type);

    eat_token(parser.lexer, #char "[");

    if !is_token(parser.lexer, #char "]") {

        if maybe_eat_token(parser.lexer, .DOUBLE_DOT) {
            array_type.resizable = true;
        } else {
            saved_inside_type_inst := parser.inside_type_inst;
            parser.inside_type_inst = false;
            array_type.dimension = parse(parser, array_type);
            parser.inside_type_inst = saved_inside_type_inst;
        }

    }

    eat_token(parser.lexer, #char "]");
    array_type.element_type = parse(parser, array_type);

    return array_type;
}

is_unary_operator :: (parser: *Parser) -> bool {
    if is_token(parser.lexer, #char "+")            return true;
    if is_token(parser.lexer, #char "-")            return true;
    if is_token(parser.lexer, #char ".")            return true;
    if is_token(parser.lexer, #char "*")            return true;
    if is_token(parser.lexer, #char "!")            return true;
    if is_token(parser.lexer, #char "$")            return true;
    if is_token(parser.lexer, #char "~")            return true;
    if is_token(parser.lexer, .DOUBLE_DOLLAR)       return true;
    if is_token(parser.lexer, .LEFT_SHIFT)          return true;
    if is_token(parser.lexer, .PREFIX_DEREFERENCE)  return true;
    if is_token(parser.lexer, .DOUBLE_DOT)          return true;
    return false;
}

parse_polymorphic_constant :: (parser: *Parser, maybe_constant: bool) -> *Polymorphic_Constant {
    polymorphic_constant := New(Polymorphic_Constant);
    polymorphic_constant.maybe_constant = maybe_constant;

    if maybe_constant {
        eat_token(parser.lexer, .DOUBLE_DOLLAR);
    } else {
        eat_token(parser.lexer, #char "$");
    }

    polymorphic_constant.expression = parse(parser, polymorphic_constant);

    if maybe_eat_token(parser.lexer, #char "/") {

        if is_token(parser.lexer, .KEYWORD_INTERFACE) {
            eat_token(parser.lexer, .KEYWORD_INTERFACE);
            polymorphic_constant.restrictions_interface = true;
        }

        polymorphic_constant.restriction = parse(parser, polymorphic_constant);
    }

    return polymorphic_constant;
}

parse_unary_operation :: (parser: *Parser) -> *Node {
    unary_operation := New(Unary_Operation);

    op := eat_token(parser.lexer);

    if op.kind == {
        case #char "+";             unary_operation.operation = .PLUS;
        case #char "-";             unary_operation.operation = .MINUS;
        case #char ".";             unary_operation.operation = .DOT;
        case #char "*";             unary_operation.operation = .POINTER;
        case #char "!";             unary_operation.operation = .NEGATE;
        case #char "~";             unary_operation.operation = .BITWISE_NOT;
        case .DOUBLE_DOT;           unary_operation.operation = .ELLIPSIS;
        case .LEFT_SHIFT; #through;
        case .PREFIX_DEREFERENCE;
            unary_operation.operation = .POINTER_DEREFERENCE;
            unary_operation.is_prefix_dereference = true;
    }

    parser.operand_precedence = unary_precedence(unary_operation.operation);
    unary_operation.expression = parse(parser, unary_operation);
    set_end_location(parser, unary_operation, peek_token(parser.lexer, -1));

    if parser.inside_type_inst && !is_token(parser.lexer, #char ".") {
        return unary_operation;
    }

    return parse_binary_operation(parser, unary_operation);
}

// dot binary operation, postfix pointer defer, posfix cast
parse_postfix :: (parser: *Parser, left: *Node) -> *Node {
    initial_left_parent := left.parent;

    binary_operation := New(Binary_Operation);

    binary_operation.operation = .DOT;
    binary_operation.left = left;
    binary_operation.left.parent = binary_operation;
    parser.node_visit(binary_operation.left, parser.user_data);

    set_start_location(parser, binary_operation, left);

    dot_token := eat_token(parser.lexer, #char ".");

    // pointer.*
    if maybe_eat_token(parser.lexer, #char "*") {
        unary_operation := New(Unary_Operation);
        unary_operation.operation = .POINTER_DEREFERENCE;

        unary_operation.expression = left;
        binary_operation.left.parent = unary_operation;

        set_start_location(parser, unary_operation, left);
        set_end_location(parser, unary_operation, peek_token(parser.lexer, -1));

        // Binary operation
        if is_operator(peek_token(parser.lexer)) && (!is_token(parser.lexer, #char "=") || !is_token(parser.lexer, #char ",", 1)) {
            return parse_binary_operation(parser, unary_operation);
        }

        // Array Subscript
        if is_token(parser.lexer, #char "[") {
            return parse_array_subscript(parser, unary_operation);
        }

        return unary_operation;
    }

    // NOTE: Postfix cast: a.(*int)
    if is_token(parser.lexer, #char "(") {
        _cast := parse_cast(parser, false, left);
        _cast.parent = initial_left_parent;
        return _cast;
    }

    // Guard?
    if is_token(parser.lexer, #char "{") || is_token(parser.lexer, #char "}") {
        return binary_operation;
    }

    right_side_token := peek_token(parser.lexer);

    // Nothing after the '.' (e.g. `if !home.` at the end of the file while editing).
    if !right_side_token {
        set_end_location(parser, binary_operation, dot_token);
        return binary_operation;
    }

    saved_min_precedence := parser.min_precedence;
    parser.min_precedence = .MEMBER;

    // right side
    if right_side_token.kind == .IDENTIFIER {
        ident_token := eat_token(parser.lexer, .IDENTIFIER);
        ident := parse_identifier(parser, ident_token);
        set_start_location(parser, ident, ident_token);
        set_end_location(parser, ident, peek_token(parser.lexer, -1));

        next_token := peek_token(parser.lexer);
        if next_token && next_token.kind == #char "." {
            binary_operation.right = parse_postfix(parser, ident);
        } else if next_token && next_token.kind == #char "[" {
            binary_operation.right = parse_array_subscript(parser, ident);
        } else if next_token && next_token.kind == #char "(" {
            binary_operation.right = parse_procedure_call(parser, ident);
        } else if next_token && (next_token.kind == .BEGIN_STRUCT_LITERAL || next_token.kind == .BEGIN_ARRAY_LITERAL) {
            binary_operation.right = parse_array_or_struct_literal(parser, ident);
        } else {
            binary_operation.right = ident;
        }

        if binary_operation.right != ident {
            set_start_location(parser, binary_operation.right, next_token);
            set_end_location(parser, binary_operation.right, peek_token(parser.lexer, -1));
        }
    } else if right_side_token.kind == .DIRECTIVE && right_side_token.string_value == "insert" {
        eat_token(parser.lexer, .DIRECTIVE);
        binary_operation.right = parse_directive_insert(parser);
        set_start_location(parser, binary_operation.right, right_side_token);
        set_end_location(parser, binary_operation.right, peek_token(parser.lexer, -1));
    }

    parser.min_precedence = saved_min_precedence;

    if binary_operation.right {
        binary_operation.right.parent = binary_operation;
        set_end_location(parser, binary_operation, binary_operation.right);
        parser.node_visit(binary_operation.right, parser.user_data);
    } else {
        set_end_location(parser, binary_operation, dot_token);
    }

    return parse_binary_operation(parser, binary_operation);
}

parse_binary_operation :: (parser: *Parser, left: *Node) -> *Node {
    result := left;

    while true {
        if is_token(parser.lexer, #char "=") && parser.inside_proc_returns {
            return result;
        }

        if is_token(parser.lexer, .TIMES_EQUAL) && parser.inside_for_modifier {
            return result;
        }

        if is_token(parser.lexer, #char ".") {
            return parse_postfix(parser, result);
        }

        op := peek_token(parser.lexer);
        if !is_operator(op) {
            return result;
        }

        operation := create_operator_from_token(op);
        precedence := binary_precedence(operation);
        if precedence <= parser.min_precedence {
            return result;
        }

        eat_token(parser.lexer);

        binary_operation := New(Binary_Operation);
        binary_operation.operation = operation;
        binary_operation.left = result;
        binary_operation.parent = result.parent;
        result.parent = binary_operation;
        parser.node_visit(result, parser.user_data);
        set_start_location(parser, binary_operation, result);
        result = binary_operation;

        // if x == { ... } is a switch, everywhere else the braces are a dotless struct literal.
        if is_token(parser.lexer, #char "{") && operation == .IS_EQUAL && parser.inside_if_condition {
            set_end_location(parser, binary_operation, op);
            return result;
        }

        if is_token(parser.lexer, token => token.kind == #char ")" || token.kind == #char "]" || token.kind == #char "}" || token.kind == #char "," || token.kind == #char ";") {
            parser.lexer.has_syntax_errors = true;
            set_end_location(parser, binary_operation, op);
            return result;
        }

        parser.operand_precedence = precedence;
        binary_operation.right = parse(parser, binary_operation);

        if binary_operation.right {
            set_end_location(parser, binary_operation, binary_operation.right);
        } else {
            set_end_location(parser, binary_operation, op);
        }
    }

    return result;
}

parse_return :: (parser: *Parser, parent_is_code := false) -> *Node {
    _return := New(Return);
    return_token := eat_token(parser.lexer, .KEYWORD_RETURN);
    _return.backticked = return_token.backticked;

    // return,invoker or return,macro_constant
    if maybe_eat_token(parser.lexer, #char ",") {
        modifier_token := eat_token(parser.lexer, .IDENTIFIER);

        if modifier_token.string_value == {
            case "invoker";
                _return.invoker = true;
            case "macro_constant";
                _return.macro_constant = true;
        }
    }

    condition: (*Token) -> bool;
    if parent_is_code {
        // NOTE: In cases like macro(a, b, #code return null); We want to parse until ')' because the semicolon is not allowed in that return statement. This type of #code is only valid as a last argument in the list so we can safely parse until ')'.
        // For example in macro(a, #code return null, b) if we only want the #code to include 'return null' we would have to pull it out to a separate variable RN :: #code return null; and call macro(a, RN, b);.
        condition = token => token.kind == #char ")";
    } else {
        condition = token => token.kind == #char ";";
    }

    _return.returns = parse_until(parser, condition, #char ",", parent=_return);
    for _return.returns it.parent = _return;

    return _return;
}

parse_continue :: (parser: *Parser) -> *Node {
    _continue := New(Continue);
    eat_token(parser.lexer, .KEYWORD_CONTINUE);

    if !is_token(parser.lexer, #char ";") {
        _continue.expression = parse(parser, _continue);
    }

    return _continue;
}

parse_defer :: (parser: *Parser) -> *Node {
    _defer := New(Defer);
    defer_token := eat_token(parser.lexer, .KEYWORD_DEFER);

    _defer.backticked = defer_token.backticked;

    // defer,scope(scope)
    if maybe_eat_token(parser.lexer, #char ",") {
        modifier_token := eat_token(parser.lexer, .IDENTIFIER);

        if modifier_token.string_value == "scope" && is_token(parser.lexer, #char "(") {
            _defer.scope = parse_scope_argument(parser, _defer);
        }
    }

    if !is_token(parser.lexer, #char ";") {
        _defer.expression = parse(parser, _defer);
    }

    return _defer;
}

parse_while :: (parser: *Parser) -> *Node {
    _while := New(While);
    eat_token(parser.lexer, .KEYWORD_WHILE);
    _while.expression = parse(parser, _while);

    if maybe_eat_token(parser.lexer, t => t.kind == .DIRECTIVE && t.string_value == "no_abc") {
        _while.no_abc = true;
    }

    _while.body = parse(parser, _while);
    return _while;
}

parse_for :: (parser: *Parser) -> *Node {
    _for := New(For);

    eat_token(parser.lexer, .KEYWORD_FOR);

    // This is temporary and will go away with future compiler betas (for #v2 ..)
    token := peek_token(parser.lexer);
    if !token return _for; // `for` at the end of the file.
    if token.kind == .DIRECTIVE && token.string_value == "v2" {
        eat_token(parser.lexer, .DIRECTIVE);
        _for.is_v2 = true;
    }

    if maybe_eat_token(parser.lexer, #char ":") {
        _for.expansion = parse_identifier(parser, eat_token(parser.lexer, .IDENTIFIER));
        if _for.expansion _for.expansion.parent = _for;
    }

    modifier_found := true;
    while modifier_found {
        // TODO: Handle multiple modifiers of the same type and report errors if there are any.
        token := peek_token(parser.lexer);
        if !token break;
        if token.kind == {
            case #char "<";
                eat_token(parser.lexer);
                _for.reversed = true;
            case #char "*";
                eat_token(parser.lexer);
                _for.by_pointer = true;
            case .TIMES_EQUAL;
                eat_token(parser.lexer);
                was_inside := parser.inside_for_modifier;
                parser.inside_for_modifier = true;
                _for.by_pointer_condition = parse(parser, _for, true);
                parser.inside_for_modifier = was_inside;
                maybe_eat_token(parser.lexer, #char ",");
            case .LESS_EQUAL;
                eat_token(parser.lexer);
                was_inside := parser.inside_for_modifier;
                parser.inside_for_modifier = true;
                _for.reversed_condition = parse(parser, _for, true);
                parser.inside_for_modifier = was_inside;
                maybe_eat_token(parser.lexer, #char ",");
            case;
                modifier_found = false;
        }
    }

    // Only iterator
    if !is_token(parser.lexer, #char ":", 1) && !is_token(parser.lexer, #char ",", 1) {
        _for.iterator = parse(parser, _for);
    } else {
        _for.value = parse_identifier(parser, eat_token(parser.lexer, .IDENTIFIER));
        _for.value.parent = _for;
        parser.node_visit(_for.value, parser.user_data);

        // @TODO: Is this correct?
        if maybe_eat_token(parser.lexer, #char ",") {
            _for.index = parse_identifier(parser, eat_token(parser.lexer, .IDENTIFIER));
            _for.index.parent = _for;
            parser.node_visit(_for.index, parser.user_data);
        }

        eat_token(parser.lexer, #char ":");
        _for.iterator = parse(parser, _for);
    }

    if maybe_eat_token(parser.lexer, t => t.kind == .DIRECTIVE && t.string_value == "no_abc") {
        _for.no_abc = true;
    }

    if maybe_eat_token(parser.lexer, t => t.kind == .DIRECTIVE && t.string_value == "no_aoc") {
        _for.no_aoc = true;
    }

    _for.body = parse(parser, _for);
    return _for;
}

parse_if :: (parser: *Parser, kind: If.If_Kind = .UNKNOWN, compile_time := false) -> *Node {
    _if := New(If);
    _if.compile_time = compile_time;

    if kind == .UNKNOWN {
        if_token: *Token;

        if is_token(parser.lexer, .KEYWORD_IFX) {
            if_token = eat_token(parser.lexer, .KEYWORD_IFX);
            _if.if_kind = .IFX;
        } else {
            if_token = eat_token(parser.lexer, .KEYWORD_IF);
            _if.if_kind = .IF;
        }
    } else {
        _if.if_kind = kind;
    }

    token := peek_token(parser.lexer);
    if token && token.kind == .DIRECTIVE && token.string_value == "complete" {
        // NOTE: Only eat the token if it's #complete. There could be #exists but then we want to parse it as a condition.
        eat_token(parser.lexer);
        _if.marked_as_complete = true;
    }

    saved_inside_if_condition := parser.inside_if_condition;
    parser.inside_if_condition = true;
    _if.condition = parse(parser, _if);
    parser.inside_if_condition = saved_inside_if_condition;

    switch := false;

    find_last_binary_operator :: (binary_operation: *Binary_Operation) -> *Binary_Operation {
        if binary_operation.right && binary_operation.right.kind == . BINARY_OPERATION {
            return find_last_binary_operator(xx binary_operation.right);
        }

        return binary_operation;
    }

    if _if.condition && _if.condition.kind == .BINARY_OPERATION {
        binary_op := find_last_binary_operator(xx _if.condition);
        switch = binary_op.operation == .IS_EQUAL && binary_op.right == null;
    }

    if !switch {
        // #no_aoc -> if true #no_aoc {}
        if maybe_eat_token(parser.lexer, t => t.kind == .DIRECTIVE && t.string_value == "no_aoc") {
            _if.no_aoc = true;
        }

        then_found, then_token := maybe_eat_token(parser.lexer, .KEYWORD_THEN);
        _if.then_keyword_used = then_found;
        parse_then := then_found || !is_token(parser.lexer, .KEYWORD_ELSE);

        if _if.if_kind == .IF || (_if.if_kind == .IFX && parse_then) {
            _if._then = parse(parser, _if, _if.if_kind == .IFX);
        }

        // NOTE: In ifs without blocks statements need the semicolon. For example: if true then print("true"); else print("false");
        // An ifx is an expression, the semicolon after it ends the enclosing statement (return ifx a then b;).
        if _if.if_kind != .IFX {
            maybe_eat_token(parser.lexer, #char ";");
        }

        else_found, else_token := maybe_eat_token(parser.lexer, .KEYWORD_ELSE);
        if else_found {
            _if.else_location = .{else_token.l0, else_token.c0, else_token.l1, else_token.c1, _if.location.file};
            _if._else = parse(parser, _if, _if.if_kind == .IFX);
        }
    } else {
        _if.if_kind = .SWITCH;

        // switch block
        if is_token(parser.lexer, #char "{") {
            _if._then = parse(parser, _if);
        }
    }

    return _if;
}

parse_case :: (parser: *Parser) -> *Node {
    _case := New(Case);
    eat_token(parser.lexer, .KEYWORD_CASE);
    _case.expression = parse(parser, _case);
    maybe_eat_token(parser.lexer, #char ";");

    _case.members = parse_until(parser, token => token.kind == .KEYWORD_CASE || token.kind == #char "}", parent = _case);

    return _case;
}

parse_break :: (parser: *Parser) -> *Node {
    _break := New(Break);
    eat_token(parser.lexer, .KEYWORD_BREAK);

    if is_token(parser.lexer, .IDENTIFIER) {
        _break.expression = parse(parser, _break);
    }

    return _break;
}

parse_remove :: (parser: *Parser) -> *Node {
    _remove := New(Remove);
    eat_token(parser.lexer, .KEYWORD_REMOVE);

    _remove.expression = parse(parser, _remove);

    return _remove;
}


parse_using :: (parser: *Parser) -> *Node {
    _using := New(Using);
    using_token := eat_token(parser.lexer, .KEYWORD_USING);

    // modifiers
    if is_token(parser.lexer, #char ",") {
        eat_token(parser.lexer, #char ",");

        modifier := eat_token(parser.lexer, .IDENTIFIER);

        if modifier.string_value == {
            case "map";
             _using.filter_type = .MAP;
            case "except";
             _using.filter_type = .EXCEPT;
            case "only";
             _using.filter_type = .ONLY;
            case "no_parameters";
             _using.no_parameters = true;
        }
    }

    if _using.filter_type != .NONE {

        if is_token(parser.lexer, #char "(") {
            _using.filters = delimited(parser, #char "(", #char ")", #char ",", _using);
        } else {
            _using.filter_expression = parse(parser, _using);
        }

    }

    _using.expression = parse(parser, _using);

    return _using;
}

// NOTE: The expression is only set if we're parsing a postfix cast
parse_cast :: (parser: *Parser, auto: bool = false, expression: *Node = null) -> *Node {
    parse_modifier :: () #expand {
        eat_token(parser.lexer, #char ",");

        modifier := eat_token(parser.lexer, .IDENTIFIER);

        if modifier.string_value == {
            case "trunc";
             _cast.truncate = true;
            case "no_check";
             _cast.no_check = true;
            case "force";
             _cast.force = true;
        }
    }

    _cast := New(Cast);
    _cast.auto = auto;

    if expression {
        set_start_location(parser, _cast, expression);
    } else {
        set_start_location(parser, _cast, peek_token(parser.lexer));
    }

    if !expression {
        eat_token(parser.lexer, ifx auto then Token.Kind.KEYWORD_AUTO_CAST else Token.Kind.KEYWORD_CAST);

        // modifiers
        while is_token(parser.lexer, #char ",") {
            parse_modifier();
        }
    } else {
        expression.parent = _cast;
        _cast.expression = expression;
        _cast.postfix = true;
    }

    if !auto && maybe_eat_token(parser.lexer, #char "(") {
        _cast.cast_expression = parse(parser, _cast);

        if !_cast.postfix {
            if maybe_eat_token(parser.lexer, #char ",") {
                _cast.function_style = true; // New cast is function like `cast(type, expression)`. The old cast is prefix like `cast(type) expression`. We need to support both of them now.
                if !is_token(parser.lexer, #char ")") {
                    _cast.expression = parse(parser, _cast);
                }
            }
        }

        while is_token(parser.lexer, #char ",") {
            parse_modifier();
        }

        eat_token(parser.lexer, #char ")");
    }

    if !_cast.postfix && !_cast.function_style {
        parser.operand_precedence = .MULTIPLICATIVE;
        _cast.expression = parse(parser, _cast);
    }

    // NOTE: For cases like a.(*int).* or cast(*int, a).* or a := b.(float) * 0.5 etc.
    set_end_location(parser, _cast, peek_token(parser.lexer, -1));
    return parse_binary_operation(parser, _cast);
}

parse_inline :: (parser: *Parser) -> *Node {
    inlined := eat_token(parser.lexer).kind == .KEYWORD_INLINE;
    next_node := parse(parser, null);
    if !next_node || !inlined return next_node;

    if next_node.kind == .PROCEDURE {
        (cast(*Procedure) next_node).flags |= .INLINE;
    }

    if next_node.kind == .PROCEDURE_CALL {
        (cast(*Procedure_Call) next_node).inlined = true;
    }

    return next_node;
}

parse_push_context :: (parser: *Parser) -> *Push_Context {
    _push_context := New(Push_Context);

    push_context_token := eat_token(parser.lexer, .KEYWORD_PUSH_CONTEXT);
    _push_context.backticked = push_context_token.backticked;

    if maybe_eat_token(parser.lexer, #char ",") {
        modifier_token := eat_token(parser.lexer, .IDENTIFIER);
        _push_context.defer_pop = modifier_token.string_value == "defer_pop";
    }

    // push_context,defer_pop(scope) pushed;
    if _push_context.defer_pop && is_token(parser.lexer, #char "(") {
        _push_context.defer_pop_scope = parse_scope_argument(parser, _push_context);
    }

    _push_context.pushed = parse(parser, _push_context);

    // @TODO: Block only?
    if !_push_context.defer_pop && is_token(parser.lexer, #char "{") {
        _push_context.block = parse_block(parser);
        _push_context.block.parent = _push_context;
    }

    return _push_context;
}

parse_operator_overload :: (parser: *Parser) -> *Node {
    operator_overload := New(Operator_Overload);

    eat_token(parser.lexer, .KEYWORD_OPERATOR);

    op := eat_token(parser.lexer);
    // assert(is_operator(op));

    if !op {
        log_error("Expected an operator after 'operator' but reached the end of the file.");
        parser.lexer.has_syntax_errors = true;
        return operator_overload;
    }

    // operator *[] ::
    if op.kind == #char "*" && maybe_eat_token(parser.lexer, #char "[") {
        eat_token(parser.lexer, #char "]");
        operator_overload.operation = .ARRAY_SUBSCRIPT_ADDRESS;
    }
    else if op.kind == #char "[" {
        // operator [] :: and operator []= ::
        eat_token(parser.lexer, #char "]");

        if maybe_eat_token(parser.lexer, #char "=") {
            operator_overload.operation = .ARRAY_SUBSCRIPT_ASSIGNMENT;
        } else {
            operator_overload.operation = .ARRAY_SUBSCRIPT;
        }

    } else {
        operator_overload.operation = create_operator_from_token(op);
    }


    if is_token(parser.lexer, #char "(") {
        return parse_procedure_call(parser, operator_overload);
    } else if maybe_eat_token(parser.lexer, .CONSTANT_DECLARATION) {
        operator_overload.procedure = parse(parser, operator_overload);
    }

    return operator_overload;
}

// @TODO: We currently don't parse ASM blocks body.
// @TODO: We want catch the ASM block probably at lexer level not in parser. (useless tokens being created)
parse_inline_assembly :: (parser: *Parser) -> *Inline_Assembly {
    inline_assembly := New(Inline_Assembly);

    if maybe_eat_token(parser.lexer, #char ",") {
        ok, modifier_token := maybe_eat_token(parser.lexer, .IDENTIFIER);
        if ok && modifier_token.string_value == "no_barrier" {
            inline_assembly.no_barrier = true;
        }
    }

    if !is_token(parser.lexer, #char "{") {
        inline_assembly.expression = parse(parser, inline_assembly);
    }

    block_start := eat_token(parser.lexer, #char "{");
    while !end(parser.lexer) && !is_token(parser.lexer, #char "}") eat_token(parser.lexer);
    block_end := eat_token(parser.lexer, #char "}");

    start_string := block_start.string_value.data;
    end_string := block_end.string_value.data;

    if block_start.kind == #char "{" && block_end.kind == #char "}" && start_string && end_string && end_string >= start_string {
        inline_assembly.body.data = start_string;
        inline_assembly.body.count = end_string - start_string + 1;
    }

    return inline_assembly;
}

parse_notes :: (parser: *Parser, parent: *Node, notes: *[..]*Note) {
    while is_token(parser.lexer, .NOTE) array_add(notes, parse_note(parser, parent));
}

parse_note :: (parser: *Parser, parent: *Node) -> *Note {
    note_token := eat_token(parser.lexer, .NOTE);
    note := New(Note);
    note.value = note_token.string_value;
    note.parent = parent;

    set_start_location(parser, note, note_token);
    set_end_location(parser, note, note_token);

    return note;
}

parse_initialize_zero :: (parser: *Parser) -> *Initialize_Zero {
    eat_token(parser.lexer, .TRIPLE_MINUS);
    return New(Initialize_Zero);
}
