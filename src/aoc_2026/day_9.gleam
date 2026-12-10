import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/order
import gleam/result
import gleam/string
import utils

pub type Trace {
  Damaged
  Obstruction
  Vertical
  Horizontal
  L
  F
  J
  Seven
}

pub type Tile {
  Fixed(one: Direction, other: Direction)
  Broken(where_it_can_go: List(Direction))
}

pub type Point =
  #(Int, Int)

pub type TileMap =
  dict.Dict(Point, Tile)

pub type FuzzyBool {
  Yes
  No
  Maybe
}

pub type TraceMap =
  dict.Dict(#(Int, Int), Trace)

pub type Direction {
  Up
  Down
  Left
  Right
}

fn line_to_traces(str: String, acc: List(Trace)) -> List(Trace) {
  case str {
    "" -> list.reverse(acc)
    "." <> rest -> line_to_traces(rest, [Damaged, ..acc])
    "#" <> rest -> line_to_traces(rest, [Obstruction, ..acc])
    "|" <> rest -> line_to_traces(rest, [Vertical, ..acc])
    "-" <> rest -> line_to_traces(rest, [Horizontal, ..acc])
    "L" <> rest -> line_to_traces(rest, [L, ..acc])
    "F" <> rest -> line_to_traces(rest, [F, ..acc])
    "J" <> rest -> line_to_traces(rest, [J, ..acc])
    "7" <> rest -> line_to_traces(rest, [Seven, ..acc])
    _ -> panic as "unrecognized trace"
  }
}

pub fn parse(input: String) {
  let lines = string.split(input, "\n")
  list.index_map(lines, fn(line, row) {
    line_to_traces(line, [])
    |> list.index_map(fn(item, col) { #(#(row, col), item) })
  })
  |> list.flatten
  |> dict.from_list
}

fn forces_below(map, point) {
  case result.unwrap(dict.get(map, point), Obstruction) {
    Damaged -> Maybe
    Obstruction -> No
    Vertical -> Yes
    Horizontal -> No
    L -> No
    F -> Yes
    J -> No
    Seven -> Yes
  }
}

fn forces_up(map, point) {
  case result.unwrap(dict.get(map, point), Obstruction) {
    Damaged -> Maybe
    Obstruction -> No
    Vertical -> Yes
    Horizontal -> No
    L -> Yes
    F -> No
    J -> Yes
    Seven -> No
  }
}

fn forces_left(map, point) {
  case result.unwrap(dict.get(map, point), Obstruction) {
    Damaged -> Maybe
    Obstruction -> No
    Vertical -> No
    Horizontal -> Yes
    L -> No
    F -> No
    J -> Yes
    Seven -> Yes
  }
}

fn forces_right(map, point) {
  case result.unwrap(dict.get(map, point), Obstruction) {
    Damaged -> Maybe
    Obstruction -> No
    Vertical -> No
    Horizontal -> Yes
    L -> Yes
    F -> Yes
    J -> No
    Seven -> No
  }
}

// we know how a point is oriented if it has two fully determined traces OR two fully blocked sides?
// anything else? if three or more sides are blocked it must be an obstruction?
fn deduce_single(map, point) -> Result(Trace, Nil) {
  let #(row, column) = point
  let up = forces_below(map, #(row - 1, column))
  let down = forces_up(map, #(row + 1, column))
  let left = forces_right(map, #(row, column - 1))
  let right = forces_left(map, #(row, column + 1))
  case up, down, left, right {
    No, No, No, _ -> Ok(Obstruction)
    No, No, _, No -> Ok(Obstruction)
    No, _, No, No -> Ok(Obstruction)
    _, No, No, No -> Ok(Obstruction)
    Yes, Yes, _, _ -> Ok(Vertical)
    _, _, No, No -> Ok(Vertical)
    _, _, Yes, Yes -> Ok(Horizontal)
    No, No, _, _ -> Ok(Horizontal)
    Yes, _, _, Yes -> Ok(L)
    _, No, No, _ -> Ok(L)
    _, Yes, _, Yes -> Ok(F)
    No, _, No, _ -> Ok(F)
    Yes, _, Yes, _ -> Ok(J)
    _, No, _, No -> Ok(J)
    _, Yes, Yes, _ -> Ok(Seven)
    No, _, _, No -> Ok(Seven)
    _, _, _, _ -> Error(Nil)
  }
}

// basic idea is constraint propagation: You begin with all points for which constraints
// are known. If those constraints are sufficient to fully determine the square and the square itself
// was not known yet, write the value for that square to the map and add all its neighbors to points_to_inspect
// because those neighbors now have new constraints too.
fn deduce_traces(map: TraceMap, points_to_inspect: List(#(Int, Int))) {
  case points_to_inspect {
    [] -> map
    [point, ..rest] -> {
      // we can pretend all nodes outside the PCB are Obstructions since you can't go there
      case result.unwrap(dict.get(map, point), Obstruction) {
        // if this node is damaged, maybe the surrounding points can help us determine what it must be
        Damaged ->
          case deduce_single(map, point) {
            Ok(trace) -> {
              let new_map = dict.insert(map, point, trace)
              let new_squares = utils.neighbors(point)
              deduce_traces(new_map, list.append(new_squares, rest))
            }
            Error(_) -> deduce_traces(map, rest)
            //nothing conclusive yet
          }

        // if this node is not Damaged, we already know what it is, so we don't have to update anything
        _ -> deduce_traces(map, rest)
      }
    }
  }
}

fn pair_compare(a: #(Int, Int), b: #(Int, Int)) {
  case int.compare(a.0, b.0) {
    order.Lt -> order.Lt
    order.Gt -> order.Gt
    order.Eq -> int.compare(a.1, b.1)
  }
}

fn character_for_trace(trace: Trace) -> String {
  case trace {
    Damaged -> "."
    Obstruction -> "#"
    Vertical -> "|"
    Horizontal -> "-"
    L -> "L"
    F -> "F"
    J -> "J"
    Seven -> "7"
  }
}

pub fn print_map(row_count, col_count, map: TraceMap) {
  int.range(0, row_count + 1, [], list.prepend)
  |> list.reverse
  |> list.map(fn(row) {
    let cols = int.range(0, col_count + 1, [], list.prepend) |> list.reverse
    cols
    |> list.map(fn(col) {
      character_for_trace(result.unwrap(dict.get(map, #(row, col)), Obstruction))
    })
    |> string.concat
    |> io.println
  })
}

fn score_map(map: TraceMap) {
  dict.fold(map, 0, fn(acc, key, val) {
    let #(row, col) = key
    let position_factor = 1 + row + { 1000 * col }
    let trace_multiplier = case val {
      Damaged -> 0
      Obstruction -> 0
      Vertical -> 2
      Horizontal -> 3
      F -> 5
      Seven -> 7
      L -> 11
      J -> 13
    }
    acc + { position_factor * trace_multiplier }
  })
}

pub fn pt_1(input: TraceMap) {
  let known_points =
    dict.filter(input, fn(_key, value) { value != Damaged }) |> dict.keys
  // start points are not just all neighboring points but also all points on the edges?
  // OTOH only the corners have enough constraints to be known, the others only if they
  // also have another non-damaged point nearby
  let neighboring_points =
    list.map(known_points, utils.neighbors) |> list.flatten |> list.unique
  let assert Ok(#(biggest_row, biggest_col)) =
    dict.keys(input) |> list.sort(pair_compare) |> list.last
  let corners = [
    #(0, 0),
    #(0, biggest_col),
    #(biggest_row, 0),
    #(biggest_row, biggest_col),
  ]
  let initial_points = list.append(corners, neighboring_points)
  let deduced_map = deduce_traces(input, initial_points)
  //print_map(biggest_row, biggest_col, deduced_map)

  score_map(deduced_map)
}

fn next_in_path(
  map: TraceMap,
  point,
  coming_from: Direction,
) -> #(#(Int, Int), Direction) {
  let assert Ok(trace) = dict.get(map, point)
  let #(row, col) = point
  echo #(point, coming_from)
  case trace, coming_from {
    Damaged, _ -> panic as "should never happen, damaged in path"
    Obstruction, _ -> panic as "should never happen, obstruction in path"
    Vertical, Down -> #(#(row - 1, col), Down)
    Vertical, Up -> #(#(row + 1, col), Up)
    Horizontal, Left -> #(#(row, col + 1), Left)
    Horizontal, Right -> #(#(row, col - 1), Right)
    L, Up -> #(#(row, col + 1), Left)
    L, Right -> #(#(row - 1, col), Down)
    F, Right -> #(#(row + 1, col), Up)
    F, Down -> #(#(row, col + 1), Left)
    J, Up -> #(#(row, col - 1), Right)
    J, Left -> #(#(row - 1, col), Down)
    Seven, Left -> #(#(row + 1, col), Up)
    Seven, Down -> #(#(row, col - 1), Right)
    typ, dir ->
      panic as { "weird path" <> string.inspect(typ) <> string.inspect(dir) }
  }
}

// follow the trace until you encounter a Damaged point
fn follow_trace(map: TraceMap, point: #(Int, Int), coming_from: Direction) {
  case result.unwrap(dict.get(map, point), Obstruction) == Damaged {
    True -> point
    False -> {
      let #(next_point, next_coming_from) =
        next_in_path(map, point, coming_from)
      follow_trace(map, next_point, next_coming_from)
    }
  }
}

fn move(point, direction) {
  let #(row, col) = point
  case direction {
    Up -> #(row - 1, col)
    Down -> #(row + 1, col)
    Left -> #(row, col - 1)
    Right -> #(row, col + 1)
  }
}

fn opposite(direction: Direction) -> Direction {
  case direction {
    Up -> Down
    Down -> Up
    Left -> Right
    Right -> Left
  }
}

// Much cleaner deducer than for part 1, based on code from Jak:
// https://discord.com/channels/768594524158427167/1580085125289353316/1580212630155427870
// https://github.com/giacomocavalieri/aoc_solutions/blob/main/src/aoc_solutions/year_2026/day_09.gleam
fn deduce_single_tile(tile_map: TileMap, point: Point, tile: Tile) -> TileMap {
  case tile {
    // no changes needed, tile is already known
    Fixed(_one, _other) -> tile_map
    Broken(where_it_can_go:) -> {
      //first, filter out where it can't go because the tile doesn't allow it
      let where_it_can_go =
        list.filter(where_it_can_go, keeping: fn(direction) {
          let neighbour = move(point, direction)
          tile_allows_connection(tile_map, neighbour, from: direction)
        })

      // Then we also get all the direction we can go to, because the neigboring tile is fixed
      let where_it_can_go_and_is_fixed =
        list.filter(where_it_can_go, keeping: fn(direction) {
          let neighbour = move(point, direction)
          is_fixed(tile_map, neighbour)
        })

      case where_it_can_go, where_it_can_go_and_is_fixed {
        // If there's only one direction where we can go then we're out of luck,
        // it means this grid can't be solved. All the fixed tiles must be connected
        // to other two!
        [_], _ | [], _ -> panic as "unsolvable grid"

        // If there's only two directions left where we can go, or we have exactly
        // two fixed neighbours. It means we have to be fixed connecting those!
        [one, other], _ | _, [one, other] ->
          dict.insert(tile_map, point, Fixed(one, other))

        // If we have to try and fill everything it gets really hard.
        // Here we use a simple enough euristic that works with todays problem.
        //
        // If we have only one fixed tile next to us we try and follow the circuit
        // that starts from it and see where it leads us.
        // If it brings us back to a neighbour of the current tile we know we can't
        // go down that path or we'd be forming a small loop!
        //
        //   A ──╮    For example here if we follow the path going right of A
        //   x   │    we arrive at x. So now we know we can connect A down or it
        //   ╰───╯    would form a closed loop with this circuit!
        //
        where_it_can_go, [circuit_direction] -> {
          let circuit_end =
            circuit_broken_end(tile_map, point, circuit_direction)
          let where_it_can_go =
            list.filter(where_it_can_go, keeping: fn(direction) {
              move(point, direction) != circuit_end
            })
          dict.insert(tile_map, point, Broken(where_it_can_go))
        }

        // Otherwise it's still broken, we just update its directions.
        _, _ -> dict.insert(tile_map, point, Broken(where_it_can_go))
      }
    }
  }
}

fn circuit_broken_end(
  mainboard: TileMap,
  point: Point,
  where_to_go_next: Direction,
) -> Point {
  let next = move(point, where_to_go_next)
  let coming_from = opposite(where_to_go_next)
  case dict.get(mainboard, next) {
    Ok(Fixed(one, other)) | Ok(Fixed(other, one)) if one == coming_from ->
      circuit_broken_end(mainboard, next, other)
    Ok(Fixed(..)) | Error(_) | Ok(Broken(_)) -> next
  }
}

fn deduce_traces_with_cycle_constraint(map: TileMap) {
  dict.fold(map, map, deduce_single_tile)
}

fn is_fixed(grid: TileMap, tile: Point) -> Bool {
  case dict.get(grid, tile) {
    Error(_) | Ok(Broken(_)) -> False
    Ok(Fixed(_, _)) -> True
  }
}

fn tile_allows_connection(
  tile_map: TileMap,
  tile: Point,
  from direction: Direction,
) -> Bool {
  case dict.get(tile_map, tile) {
    Ok(Fixed(a, b)) -> a == opposite(direction) || b == opposite(direction)
    Ok(Broken(where_it_can_go:)) ->
      list.contains(where_it_can_go, opposite(direction))
    Error(_) -> False
  }
}

pub fn converge(f, n) {
  let applied = f(n)
  case applied == n {
    True -> n
    False -> converge(f, applied)
  }
}

fn trace_to_tile(tracemap: TraceMap) -> TileMap {
  dict.filter(tracemap, fn(_k, v) { v != Obstruction })
  |> dict.map_values(fn(_key, trace) {
    case trace {
      Damaged -> Broken([Up, Down, Left, Right])
      Vertical -> Fixed(Up, Down)
      Horizontal -> Fixed(Left, Right)
      L -> Fixed(Up, Right)
      F -> Fixed(Right, Down)
      J -> Fixed(Left, Up)
      Seven -> Fixed(Left, Down)
      Obstruction -> panic as "should not be in here anymore"
    }
  })
}

fn tile_to_trace(tilemap: TileMap) -> TraceMap {
  dict.map_values(tilemap, fn(_key, tile) {
    case tile {
      Broken(_) -> Damaged
      Fixed(Up, Down) -> Vertical
      Fixed(Left, Right) -> Horizontal
      Fixed(Up, Right) -> L
      Fixed(Up, Left) -> J
      Fixed(Down, Right) -> F
      Fixed(Down, Left) -> Seven
      Fixed(Down, Up) -> Vertical
      Fixed(Right, Left) -> Horizontal
      Fixed(Right, Up) -> L
      Fixed(Left, Up) -> J
      Fixed(Right, Down) -> F
      Fixed(Left, Down) -> Seven
      _ -> panic as "should never happen"
    }
  })
}

pub fn pt_2(input: TraceMap) {
  let assert Ok(#(biggest_row, biggest_col)) =
    dict.keys(input) |> list.sort(pair_compare) |> list.last
  let tile_map = trace_to_tile(input)
  let deduced_map = converge(deduce_traces_with_cycle_constraint, tile_map)
  let deduced_trace_map = tile_to_trace(deduced_map)
  print_map(biggest_row, biggest_col, deduced_trace_map)

  score_map(deduced_trace_map)
}
