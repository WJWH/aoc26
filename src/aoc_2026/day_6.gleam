import gleam/dict
import gleam/int
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import iv

const node_1_position = #(47, 30)

fn safe_int_parse(s) {
  let assert Ok(i) = int.parse(s)
  i
}

type Graph =
  dict.Dict(Int, List(Int))

fn graph_insert_bidirectional(graph: Graph, from: Int, to: Int) -> Graph {
  graph
  |> dict.upsert(from, fn(existing) {
    case existing {
      option.Some(items) -> [to, ..items]
      option.None -> [to]
    }
  })
  |> dict.upsert(to, fn(existing) {
    case existing {
      option.Some(items) -> [from, ..items]
      option.None -> [from]
    }
  })
}

fn parse_single(graph: Graph, str: String) -> Graph {
  let assert Ok(#(from_s, tos)) = string.split_once(str, "-")
  let from = safe_int_parse(from_s)
  string.split(tos, ",")
  |> list.map(safe_int_parse)
  |> list.fold(graph, fn(acc, target) {
    graph_insert_bidirectional(acc, target, from)
  })
}

pub fn parse(input: String) -> Graph {
  input
  |> string.split("\n")
  |> list.fold(dict.new(), parse_single)
}

//idee: je kan early exit doen als je hoger bent dan de best_known?
fn flood_fill_loop(
  graph: Graph,
  todos: iv.Array(#(Int, Int)),
  distances: dict.Dict(Int, Int),
) {
  case iv.is_empty(todos) {
    True -> distances
    False -> {
      let assert Ok(#(node, new_distance)) = iv.get(todos, 0)
      let new_todos = iv.drop_first(todos, 1)
      let available_distance =
        result.unwrap(dict.get(distances, node), 99_999_999_999)
      case new_distance < available_distance {
        False -> flood_fill_loop(graph, new_todos, distances)
        // we've seen this node already with a lower value, so this todo is discarded
        True -> {
          // generate new todos and recurse
          let new_distances = dict.insert(distances, node, new_distance)
          let node_neighbors = result.unwrap(dict.get(graph, node), [])
          // all neighbors of this node can be reached with one extra hop
          let extra_todos =
            list.map(node_neighbors, fn(nn) { #(nn, new_distance + 1) })
            |> iv.from_list
          flood_fill_loop(
            graph,
            iv.concat(new_todos, extra_todos),
            new_distances,
          )
        }
      }
    }
  }
}

fn flood_fill(graph: Graph, start_node: Int) {
  flood_fill_loop(graph, iv.from_list([#(start_node, 0)]), dict.new())
}

pub fn pt_1(input: Graph) {
  // the grid is square, so only corners have 2 edges, non-corner nodes on the rim have 3 and the rest have 4
  let corners =
    dict.map_values(input, fn(_key, value) { list.length(value) })
    |> dict.filter(fn(_key, value) { value == 2 })
    |> dict.keys
  // the one in the middle is the one with the same distance to all corners
  let distances_from_corners =
    corners
    |> list.take(3)
    |> list.map(flood_fill(input, _))

  input
  |> dict.keys
  |> list.filter(fn(node) {
    let distances =
      list.map(distances_from_corners, fn(distance_map) {
        safe_get(distance_map, node)
      })
    list.length(list.unique(distances)) == 1
  })
  |> list.first
}

fn safe_get(d, k) {
  result.lazy_unwrap(dict.get(d, k), fn() { panic })
}

fn pair_sum(a: #(Int, Int), b: #(Int, Int)) {
  #(a.0 + b.0, a.1 + b.1)
}

fn flip_coords_around_column(grid) {
  let colnr = node_1_position.1
  dict.map_values(grid, fn(_key, value) {
    let #(row, col) = value
    #(row, 2 * colnr - col)
  })
}

// rotates around the place where node 1 is
fn rotate_90_degrees(grid: dict.Dict(Int, #(Int, Int))) {
  dict.map_values(grid, fn(_key, value) {
    #(
      node_1_position.0 + { value.1 - node_1_position.1 },
      node_1_position.1 - { value.0 - node_1_position.0 },
    )
  })
}

fn pos123_ok(grid: dict.Dict(Int, #(Int, Int))) {
  // pos 1 is always correct
  safe_get(grid, 2) == #(29, 59) && safe_get(grid, 3) == #(56, 35)
}

// heavily inspired by https://www.reddit.com/r/adventofcode/comments/1ye7rmb/2026_day_6_untangling_visualization/
// and https://www.reddit.com/r/adventofcode/comments/1yec3uq/2026_day_6_obscured_airfield/
pub fn pt_2(input: Graph) {
  // the grid is square, so only corners have 2 edges, non-corner nodes on the rim have 3 and the rest have 4
  let corners =
    dict.map_values(input, fn(_key, value) { list.length(value) })
    |> dict.filter(fn(_key, value) { value == 2 })
    |> dict.keys

  let top_left = result.lazy_unwrap(list.first(corners), fn() { panic })
  let distances_from_topleft = flood_fill(input, top_left)
  let top_right =
    list.drop(corners, 1)
    |> list.sort(fn(a, b) {
      int.compare(
        safe_get(distances_from_topleft, a),
        safe_get(distances_from_topleft, b),
      )
    })
    |> list.first
    |> result.lazy_unwrap(fn() { panic })
  let distances_from_topright = flood_fill(input, top_right)
  let minimum_number = safe_get(distances_from_topright, top_left)

  // we really only need coordinates for nodes 1, 2 ,3 and 2026, no need
  // to compute the coordinates for any others
  let node_coords =
    list.map([1, 2, 3, 2026], fn(node) {
      let dist_from_topleft = safe_get(distances_from_topleft, node)
      let dist_from_topright = safe_get(distances_from_topright, node)
      let node_number = dist_from_topleft + dist_from_topright
      let row = { node_number - minimum_number } / 2
      let column = dist_from_topleft - row
      #(node, #(row, column))
    })
    |> dict.from_list

  // node 1 is on coords 11,20 by definition, shift the whole grid there
  let node_1 = safe_get(node_coords, 1)
  let drow = node_1_position.0 - node_1.0
  let dcolumn = node_1_position.1 - node_1.1
  let shift_vector = #(drow, dcolumn)
  let shifted_coords =
    dict.map_values(node_coords, fn(_key, value) {
      pair_sum(value, shift_vector)
    })
  // a 2d grid can have 8 orientations
  [
    shifted_coords,
    rotate_90_degrees(shifted_coords),
    rotate_90_degrees(rotate_90_degrees(shifted_coords)),
    rotate_90_degrees(rotate_90_degrees(rotate_90_degrees(shifted_coords))),
    flip_coords_around_column(shifted_coords),
    rotate_90_degrees(flip_coords_around_column(shifted_coords)),
    rotate_90_degrees(
      rotate_90_degrees(flip_coords_around_column(shifted_coords)),
    ),
    rotate_90_degrees(
      rotate_90_degrees(
        rotate_90_degrees(flip_coords_around_column(shifted_coords)),
      ),
    ),
  ]
  |> list.filter(pos123_ok)
  |> list.first
  |> result.lazy_unwrap(fn() { panic })
  |> dict.get(2026)
}
