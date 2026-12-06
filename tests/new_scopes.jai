#import "Basic";

Thing :: struct (N: int) {
    values: [N] int;
}

Point :: struct { x, y: int; }

// #scope_caller
Alpha :: (c1 := #scope_caller) #expand {
    value := 19;
    Beta(c1);
}

Beta :: (c1: Scope, c2 := #scope_caller) #expand {
    result := c1.value + c2.value;
    print("Result is %\n", result);
}

// Get scope directives
add :: (a: int, b: int) -> sum: int {
    return a + b;
}

get_scopes :: () {
    x := 3;

    current   :: #scope_current;
    ident     :: #scope_ident(x);
    arguments :: #scope_arguments(add);
    returns   :: #scope_returns(add);
    constants :: #scope_constants(Thing);
    body      :: #scope_body(add);
    parent    :: #scope_parent(current);
    outer     :: #scope_parent();

    null_scope: Scope = null;

    if #scope_parent() == null_scope {
        print("No parent\n");
    }

    if current != outer  print("Different scopes\n");

    #if constants != null {
        print("Has constants\n");
    } else {
        print("No constants\n");
    }
}

// #scope_make, #scope_bind, #insert,scope()
Iterate_Macro :: (num_iterations: int, body: Code) #expand {
    iterator :: #scope_make(#scope_parent(body));
    user :: #scope_make(iterator);

    for index: 0..num_iterations-1 {
        value := index*index + 1;

        #scope_bind(iterator)(index, value);
        #insert,scope(user) body;
    }
}

List :: struct {
    items: [4] int;
}

for_expansion :: (list: *List, body: Code, flags: For_Flags, iterators: Scope, body_scope: Scope) #expand {
    for item, item_index: list.items {
        it := item;
        it_index := item_index;

        #scope_bind(iterators)(it, it_index);
        #insert,scope(body_scope) (remove={}) body;
    }
}

// defer,scope()
Deferred :: (cs := #scope_caller) #expand {
    defer,scope(cs) print("Done with caller's scope.\n");

    defer,scope(cs) {
        print("Block ");
        print("defer\n");
    }
}

defer_in_higher_scope :: () {
    x := 3;

    if x > 5 {
        defer,scope(#scope_ident(x)) print("Done!\n");
    }

    defer print("Normal defer\n");
}

// push_context,defer_pop()
Push :: (new_context: #Context, caller := #scope_caller) #expand {
    push_context,defer_pop(caller) new_context;
}

push_without_scope :: () {
    new_context: #Context;
    push_context,defer_pop new_context;
    print("Pushed\n");
}

// return,invoker
Check :: (value: int) #expand {
    if value < 0  return,invoker false, .{};
    if value == 0 return,invoker true, {};
}

Check_Simple :: (value: int) #expand {
    if value < 0 {
        return,invoker;
    }
}

checked :: (value: int) -> bool, Point {
    Check(value);
    return true, .{value, value};
}

checked_simple :: (value: int) {
    Check_Simple(value);
    print("Checked\n");
}

// Dotless struct literal after ==
operator == :: (a: Point, b: Point) -> bool {
    return a.x == b.x && a.y == b.y;
}

Slot :: struct { index: int; }

operator == :: (a: Slot, b: Slot) -> int {
    return ifx a.index == b.index then 1 else 0;
}

is_true :: (value: bool) -> bool {
    return value;
}

struct_literal_compare :: () {
    a := Point.{1, 2};

    same := a == {1, 2};
    print("%\n", a == {x = 1, y = 2});

    if (a == {1, 2}) {
        print("Same\n");
    }

    // Inside the if condition but nested in brackets
    slot := Slot.{1};
    flags := bool.[false, true];

    if is_true(a == {1, 2}) {
        print("Same in call\n");
    }

    if flags[slot == {1}] {
        print("Same in subscript\n");
    }

    if bool.[a == {1, 2}][0] {
        print("Same in array literal\n");
    }

    if is_true(a == {1, 2}) == {
        case true;  print("Switch after call\n");
        case false; print("Never\n");
    }

    while a == {1, 2} {
        print("Same in while\n");
        break;
    }

    // Still a switch
    if a.x == {
        case 1; print("One\n");
        case;   print("Other\n");
    }
}

main :: () {
    value := 23;
    Alpha();

    get_scopes();

    name := "Humperdinck";
    Iterate_Macro(3, #code { print("[%] value %, name '%'\n", index, value, name); });

    list: List;
    for list {
        print("% %\n", it, it_index);
    }

    Deferred();
    defer_in_higher_scope();

    Push(context);
    push_without_scope();

    ok, point := checked(1);
    checked_simple(1);

    struct_literal_compare();
}

after_all :: 1;
