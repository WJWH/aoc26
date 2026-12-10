import gleam/bool
import gleam/dict
import gleam/float
import gleam/int
import gleam/list
import gleam/pair
import gleam/result
import gleam/set
import gleam/string
import gleamy/priority_queue

import utils

pub type Element {
  Obstruction
  Path
  Start
  Target
}

// row,column
pub type Point =
  #(Int, Int)

pub type Labyrinth =
  dict.Dict(Point, Element)

fn line_to_traces(str: String, acc: List(Element)) -> List(Element) {
  case str {
    "" -> list.reverse(acc)
    "#" <> rest -> line_to_traces(rest, [Obstruction, ..acc])
    " " <> rest -> line_to_traces(rest, [Obstruction, ..acc])
    "." <> rest -> line_to_traces(rest, [Path, ..acc])
    "@" <> rest -> line_to_traces(rest, [Start, ..acc])
    "S" <> rest -> line_to_traces(rest, [Target, ..acc])
    _ -> panic as "unrecognized trace"
  }
}

pub fn parse(input: String) -> Labyrinth {
  let lines = string.split(input, "\n")
  list.index_map(lines, fn(line, row) {
    line_to_traces(line, [])
    |> list.index_map(fn(item, col) { #(#(row, col), item) })
  })
  |> list.flatten
  |> dict.from_list
}

// Dijkstra's algorithm
pub fn dijkstra(
  start: solution,
  target: solution,
  cost: fn(solution, solution) -> Float,
  expand: fn(solution) -> List(solution),
) -> Result(#(Float, List(solution)), Nil) {
  let initial_state = empty_dijkstra_state(start)
  let search_result = run_dijkstra(initial_state, target, cost, expand)
  case search_result {
    Error(Nil) -> Error(Nil)
    // no path was found
    Ok(#(distances, prevs)) -> {
      // now we figure out the path from the prevs and the total cost
      let assert Ok(cost_to_target) = dict.get(distances, target)
      Ok(#(
        cost_to_target,
        list.reverse(find_path_from_prevs(prevs, target, start)),
      ))
    }
  }
}

fn find_path_from_prevs(
  parents: dict.Dict(solution, solution),
  current: solution,
  target: solution,
) -> List(solution) {
  use <- bool.guard(current == target, [target])
  let assert Ok(parent_of_current) = dict.get(parents, current)
  [current, ..find_path_from_prevs(parents, parent_of_current, target)]
}

// checks if the new cost is better than the previous ones (if it exists), and updates the state if required
fn update_if_better(dijkstra_state, update_tuple) {
  let #(queue, distances, prevs) = dijkstra_state
  let #(from, to, cost_of_to) = update_tuple
  case dict.get(distances, to) {
    Error(Nil) -> {
      // update state because nothing was known about this node and so it's the best by default
      let new_distances = dict.insert(distances, to, cost_of_to)
      let new_prevs = dict.insert(prevs, to, from)
      let new_queue = priority_queue.push(queue, #(cost_of_to, to))
      #(new_queue, new_distances, new_prevs)
    }
    Ok(existing) ->
      case existing <=. cost_of_to {
        // nothing needs to be done, because best known state was better than the proposed update
        True -> dijkstra_state
        // update state because the proposed update is a shorter path than the best one so far
        False -> {
          let new_distances = dict.insert(distances, to, cost_of_to)
          let new_prevs = dict.insert(prevs, to, from)
          let new_queue = priority_queue.push(queue, #(cost_of_to, to))
          #(new_queue, new_distances, new_prevs)
        }
      }
  }
}

pub type DijkstraState(solution) =
  #(
    priority_queue.Queue(#(Float, solution)),
    dict.Dict(solution, Float),
    dict.Dict(solution, solution),
  )

pub fn empty_dijkstra_state(start) {
  let initial_queue =
    priority_queue.new(fn(a: #(Float, solution), b: #(Float, solution)) {
      float.compare(a.0, b.0)
    })
    // start with the initial element at zero cost
    |> priority_queue.push(#(0.0, start))
  let initial_distances = [#(start, 0.0)] |> dict.from_list
  let initial_prevs = dict.new()
  #(initial_queue, initial_distances, initial_prevs)
}

pub fn run_dijkstra(
  dijkstra_state: DijkstraState(solution),
  target: solution,
  cost: fn(solution, solution) -> Float,
  expand: fn(solution) -> List(solution),
) -> Result(#(dict.Dict(solution, Float), dict.Dict(solution, solution)), Nil) {
  let #(queue, distances, prevs) = dijkstra_state
  case priority_queue.pop(queue) {
    // No solution was found
    Error(Nil) -> Error(Nil)
    // We have at least one more solution to check
    Ok(#(#(current_cost, current), rest)) -> {
      case current == target {
        // Solution!
        True -> Ok(#(distances, prevs))
        // Otherwise, update the shortest known dists and prevs for all neighbors IF the solution is the cheapest known yet
        False -> {
          let new_states =
            expand(current)
            |> list.map(fn(new) {
              #(current, new, current_cost +. cost(current, new))
            })
          let new_dijkstra_state =
            list.fold(new_states, #(rest, distances, prevs), update_if_better)
          run_dijkstra(new_dijkstra_state, target, cost, expand)
        }
      }
    }
  }
}

fn find_shortest_path(input: Labyrinth, pair: #(Point, Point)) {
  let #(start, target) = pair
  // state is a point in the grid
  let get_next_states = fn(point: Point) {
    // next states for a point are its non-wall neighbors
    point
    |> utils.neighbors
    |> list.filter(fn(maybe_point) {
      result.unwrap(dict.get(input, maybe_point), Obstruction) != Obstruction
    })
  }
  // cost is always 1 in this case
  let get_next_cost = fn(_state1, _state2) { 1.0 }
  let assert Ok(#(path_length, _path)) =
    dijkstra(start, target, get_next_cost, get_next_states)
  #(start, float.round(path_length))
}

pub fn pt_1(input: Labyrinth) {
  let start_points =
    dict.filter(input, fn(_key, val) { val == Start })
    |> dict.keys
    |> list.sort(utils.pair_compare)
  let end_points =
    dict.filter(input, fn(_key, val) { val == Target })
    |> dict.keys
    |> list.sort(utils.pair_compare)
  // the Nth source is always matched with the Nth target, so we can just use
  // zip to match them up then map a* over each pair
  list.zip(start_points, end_points)
  |> list.map(find_shortest_path(input, _))
  |> list.chunk(fn(x) {
    let #(#(row, _col), _path_length) = x
    row
  })
  |> list.map(list.map(_, pair.second))
  |> list.map(int.sum)
  |> int.product
}

// hoe simultaan doen??
// state = List(robot_position)
// next_states altijd genereren uit [up,down,left,right] en niet updaten als dat een muur blijkt
// is_done als state == List(targets)
// cost kan hetzelfde blijven

type Direction {
  Up
  Down
  Left
  Right
}

fn maybe_adjust_point(
  map: Labyrinth,
  point: Point,
  direction: Direction,
) -> Point {
  // move in that direction, but only if there's free space there
  let #(row, col) = point
  let possible_new_point = case direction {
    Up -> #(row - 1, col)
    Down -> #(row + 1, col)
    Left -> #(row, col - 1)
    Right -> #(row, col + 1)
  }
  case result.unwrap(dict.get(map, possible_new_point), Obstruction) {
    Obstruction -> point
    _ -> possible_new_point
  }
}

fn manhattan_distance(a, b) {
  let #(a0, a1) = a
  let #(b0, b1) = b
  int.absolute_value(a0 - b0) + int.absolute_value(a1 - b1)
}

fn synchronous_heuristic(targets: List(Point), currents: List(Point)) -> Int {
  // sum of distances from  targets
  list.map2(targets, currents, manhattan_distance)
  |> list.fold(0, int.max)
  |> int.add(1)
}

fn synchronous_path_finding(input: Labyrinth, starts_and_ends) {
  let starts = list.map(starts_and_ends, pair.first)
  let ends = list.map(starts_and_ends, pair.second)
  let _get_next_states = fn(points: List(Point)) -> List(List(Point)) {
    // update in all directions, but robot doesn't move if the point it would move to is a wall
    [Up, Down, Left, Right]
    |> list.map(fn(direction) {
      list.map(points, fn(point) { maybe_adjust_point(input, point, direction) })
    })
  }
  let heuristic = fn(currents) { synchronous_heuristic(currents, ends) }
  a_star(input, starts, ends, heuristic)
}

// more or less directly from the wikipedia article for A*, but without path tracking since we
// only need the path length
pub fn a_star(map, start, goal, h) {
  // The set of discovered nodes that may need to be (re-)expanded.
  // Initially, only the start node is known.
  // This is usually implemented as a min-heap or priority queue rather than a hash-set.
  let open_set =
    priority_queue.new(fn(a: #(Int, solution), b: #(Int, solution)) {
      int.compare(a.0, b.0)
    })
    // start with the initial element at zero cost
    |> priority_queue.push(#(0, start))

  // For node n, g_score[n] is the currently known cost of the cheapest path from start to n.
  // lookups in g_score have a default value of Infinity
  let g_score = dict.new() |> dict.insert(start, 0)

  echo astar_loop(map, goal, open_set, g_score, h, set.new())
}

fn astar_loop(
  map: Labyrinth,
  goal: List(Point),
  open_set: priority_queue.Queue(#(Int, List(Point))),
  g_score: dict.Dict(List(Point), Int),
  heuristic,
  already_seen: set.Set(List(Point)),
) {
  case priority_queue.pop(open_set) {
    // Open set is empty but goal was never reached
    Error(Nil) -> Error(Nil)
    Ok(#(#(_current_score, current), rest)) -> {
      let new_seen_set = set.insert(already_seen, current)
      case current == goal {
        // return path length
        True -> dict.get(g_score, current)
        False -> {
          let neighbors =
            [Up, Down, Left, Right]
            |> list.map(fn(direction) {
              list.map(current, fn(point) {
                maybe_adjust_point(map, point, direction)
              })
            })
            |> list.filter(fn(new) { !set.contains(new_seen_set, new) })

          let #(updated_g_score, updated_queue) =
            list.fold(neighbors, #(g_score, rest), fn(acc, neighbor) {
              let #(g_score, rest) = acc
              let tentative_gscore =
                result.unwrap(dict.get(g_score, current), 9_999_999_999) + 1
              let best_known_gscore_for_neighbor =
                result.unwrap(dict.get(g_score, neighbor), 9_999_999_999)

              case tentative_gscore < best_known_gscore_for_neighbor {
                // no changes needed if false
                False -> acc
                // This path to neighbor is better than any previous one. Record it!
                True -> {
                  let new_g_score =
                    dict.insert(g_score, neighbor, tentative_gscore)
                  let new_rest =
                    priority_queue.push(rest, #(
                      heuristic(neighbor) + tentative_gscore,
                      neighbor,
                    ))
                  #(new_g_score, new_rest)
                }
              }
            })
          astar_loop(
            map,
            goal,
            updated_queue,
            updated_g_score,
            heuristic,
            new_seen_set,
          )
        }
      }
    }
  }
}

// updated to A* because Dijkstra seemed to be too slow. But in the end this one wasn't
// all that fast either so who knows
pub fn pt_2(input: Labyrinth) {
  let start_points =
    dict.filter(input, fn(_key, val) { val == Start })
    |> dict.keys
    |> list.sort(utils.pair_compare)
  let end_points =
    dict.filter(input, fn(_key, val) { val == Target })
    |> dict.keys
    |> list.sort(utils.pair_compare)
  // the Nth source is always matched with the Nth target, so we can just use
  // zip to match them up then map a* over each pair
  list.zip(start_points, end_points)
  |> list.chunk(fn(x) {
    let #(start, _end) = x
    pair.first(start)
  })
  |> list.map(synchronous_path_finding(input, _))
  |> result.values
  |> int.product
}
// Pretty slow for some reason (takes 129 seconds) but it gives the correct answer so meh
