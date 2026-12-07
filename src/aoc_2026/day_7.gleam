import child_process
import child_process/stdio
import gleam/dict
import gleam/int
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import gleam/string_tree
import simplifile

pub type Location {
  Absolute(Int, Int)
  Relative(String, Int, Int)
  Between(String, String)
}

pub type Instructions =
  dict.Dict(String, Location)

fn parse_single(str: String) {
  let splitted = string.split(str, " ")
  case splitted {
    [pos, "is", "between", loc1, "and", loc2] -> #(pos, Between(loc1, loc2))
    [pos, "is", "at", location] -> {
      let assert [x, y] =
        string.split(location, ",")
        |> list.map(fn(i) { result.unwrap(int.parse(i), 0) })
      #(pos, Absolute(x, y))
    }
    [pos, "is", distance, "from", location] -> {
      let assert [dx, dy] =
        string.split(distance, ",")
        |> list.map(fn(i) { result.unwrap(int.parse(i), 0) })
      #(pos, Relative(location, dx, dy))
    }
    _ -> panic as "Unexpected rule"
  }
}

pub fn fix_up_doubles(instructions: List(#(String, Location))) {
  let doubles =
    instructions
    |> list.fold(dict.new(), fn(acc, new) {
      let #(pos, location) = new
      dict.upsert(acc, pos, fn(x) {
        case x {
          option.Some(rest) -> [location, ..rest]
          option.None -> [location]
        }
      })
    })
    |> dict.filter(fn(_key, value) { list.length(value) > 1 })

  doubles
  |> dict.to_list
  |> list.map(fn(x) { echo x })
  // er zijn zelfs triples OMG

  instructions
}

fn follow_instructions(
  locations: Instructions,
  location_to_find: String,
) -> #(Instructions, Int, Int) {
  case dict.get(locations, location_to_find) {
    Ok(Absolute(x, y)) -> #(locations, x, y)
    Ok(Relative(loc, dx, dy)) -> {
      let #(new_locations, x, y) = follow_instructions(locations, loc)
      let new_new_locations =
        dict.insert(new_locations, location_to_find, Absolute(x + dx, y + dy))
      #(new_new_locations, x + dx, y + dy)
    }
    Ok(Between(loc1, loc2)) -> {
      let #(new_locations, x1, y1) = follow_instructions(locations, loc1)
      let #(new_new_locations, x2, y2) =
        follow_instructions(new_locations, loc2)
      let new_new_new_locations =
        dict.insert(
          new_new_locations,
          location_to_find,
          Absolute({ x1 + x2 } / 2, { y1 + y2 } / 2),
        )
      #(new_new_new_locations, { x1 + x2 } / 2, { y1 + y2 } / 2)
    }
    Error(_) -> panic as { "unknown location" <> location_to_find }
  }
}

fn answer_from_result_tuple(tup) {
  let #(_, x, y) = tup
  #(x, y)
}

pub fn pt_1(input: String) {
  input
  |> string.split("\n")
  |> list.map(parse_single)
  |> dict.from_list
  |> follow_instructions("SHOVEL")
  |> answer_from_result_tuple
}

// it turns out the system of equations are is underdefined and you need Gaussian elimination to solve
// as is tradition I will shop this out to z3

fn find_identifiers(rule: #(String, Location)) {
  let #(loc1, ruletype) = rule
  case ruletype {
    Absolute(_, _) -> [loc1]
    Relative(loc2, _, _) -> [loc1, loc2]
    Between(loc2, loc3) -> [loc1, loc2, loc3]
  }
}

fn ask_z3(st: string_tree.StringTree) {
  let complete_input = string_tree.to_string(st)
  let random_name = int.random(10_000_000) |> int.to_string
  let temp_file_name = "/tmp/" <> random_name <> ".smt"
  let _ = simplifile.write(temp_file_name, complete_input)
  let assert Ok(output) =
    child_process.from_file("/home/linuxbrew/.linuxbrew/bin/z3")
    |> child_process.arg(temp_file_name)
    |> child_process.run(stdio.capture(True))
  let child_process.Output(_status_code, output) = output
  output
}

fn create_z3_file(unique_identifiers, instructions: List(#(String, Location))) {
  // First for all identifiers we generate Real variables for their x and y values:
  // (declare-const Ax Real)
  // (declare-const Ay Real)
  let tree =
    list.fold(unique_identifiers, string_tree.new(), fn(acc, new) {
      let acc =
        string_tree.append(
          acc,
          string.concat(["(declare-const ", new, "x Real)\n"]),
        )
      string_tree.append(
        acc,
        string.concat(["(declare-const ", new, "y Real)\n"]),
      )
    })
  // then some assertions based on instruction type
  let tree =
    list.fold(instructions, tree, fn(acc, new) {
      let #(target, rule) = new
      case rule {
        Absolute(x, y) -> {
          // (assert (= Ax 10606.0))
          // (assert (= Ay 13707.0))
          let acc =
            string_tree.append(
              acc,
              string.concat([
                "(assert (= ",
                target,
                "x ",
                string.inspect(x),
                ".0))\n",
              ]),
            )
          string_tree.append(
            acc,
            string.concat([
              "(assert (= ",
              target,
              "y ",
              string.inspect(y),
              ".0))\n",
            ]),
          )
        }
        Relative(loc2, x, y) -> {
          // (assert (= Bx (+ Ax 17.0)))
          // (assert (= By (+ Ay -161.0)))
          let acc =
            string_tree.append(
              acc,
              string.concat([
                "(assert (= ",
                target,
                "x (+ ",
                loc2,
                "x ",
                string.inspect(x),
                ".0)))\n",
              ]),
            )
          string_tree.append(
            acc,
            string.concat([
              "(assert (= ",
              target,
              "y (+ ",
              loc2,
              "y ",
              string.inspect(y),
              ".0)))\n",
            ]),
          )
        }
        Between(loc2, loc3) -> {
          // (assert (= Dx (/ (+ Ex Bx) 2.0)))
          // (assert (= Dy (/ (+ Ey By) 2.0)))
          let acc =
            string_tree.append(
              acc,
              string.concat([
                "(assert (= ",
                target,
                "x (/ (+ ",
                loc2,
                "x ",
                loc3,
                "x) 2.0)))\n",
              ]),
            )
          string_tree.append(
            acc,
            string.concat([
              "(assert (= ",
              target,
              "y (/ (+ ",
              loc2,
              "y ",
              loc3,
              "y) 2.0)))\n",
            ]),
          )
        }
      }
    })

  // finally ask z3 to answer the question
  let tree = string_tree.append(tree, "(check-sat)\n")
  string_tree.append(tree, "(get-value (Xx Xy))\n")
}

fn extract_output(output: String) {
  // shape is sat\n((Xx 12567.0)\n (Xy 15474.0))\n
  case output {
    "sat\n((Xx " <> rest -> {
      let assert Ok(#(first, rest)) = string.split_once(rest, ".")
      case rest {
        "0)\n (Xy " <> rest -> {
          let assert Ok(#(second, _rest)) = string.split_once(rest, ".")
          string.concat([first, ",", second])
        }
        _ -> panic
      }
    }
    _ -> panic
  }
}

pub fn pt_2(input: String) {
  let instructions =
    input
    |> string.split("\n")
    |> list.map(parse_single)

  let unique_identifiers =
    list.map(instructions, find_identifiers) |> list.flatten |> list.unique

  let tree = create_z3_file(unique_identifiers, instructions)
  ask_z3(tree)
  |> extract_output
}
