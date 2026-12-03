import gleam/int
import gleam/list
import gleam/order
import gleam/set
import gleam/string

type TreePos =
  #(Int, Int)

fn tree_indices(str: String, current_index: Int, indices: List(Int)) {
  case str {
    "" -> indices
    "#" <> rest ->
      tree_indices(rest, current_index + 1, [current_index, ..indices])
    "." <> rest -> tree_indices(rest, current_index + 1, indices)
    _ -> panic
  }
}

pub fn parse(input: String) {
  let lines = string.split(input, "\n")
  let indices = list.map(lines, tree_indices(_, 0, []))
  let indexed_trees =
    list.index_map(indices, fn(columns, row) { #(row, columns) })
  let pairs =
    list.index_map(indices, fn(columns, row) {
      list.map(columns, fn(column) { #(row, column) })
    })
    |> list.flatten
  let tree_map = set.from_list(pairs)
  #(tree_map, indexed_trees)
}

fn find_straight_squares_for_row(
  tree_map: set.Set(TreePos),
  row_tuple: #(Int, List(Int)),
) {
  let #(row, columns) = row_tuple
  let combinations = list.combination_pairs(columns)
  // for each combination treat the coords as the top corners of a possible square
  // it's only a square if the bottom corners also exist
  list.count(combinations, fn(combination) {
    let #(left, right) = combination
    let square_size = right - left

    set.contains(tree_map, #(row + square_size, left))
    && set.contains(tree_map, #(row + square_size, right))
  })
}

pub fn pt_1(input: #(set.Set(TreePos), List(#(Int, List(Int))))) {
  let #(tree_map, indexed_trees) = input

  list.map(indexed_trees, find_straight_squares_for_row(tree_map, _))
  |> int.sum
}

fn compare_pair(a, b) {
  let #(a1, a2) = a
  let #(b1, b2) = b
  case int.compare(a1, b1) {
    order.Lt -> order.Lt
    order.Gt -> order.Gt
    order.Eq -> int.compare(a2, b2)
  }
}

// Same idea as before, but now the top two coordinates don't have to lie on the same row
// Because squares are rotatable, we only need to check combinations where the first coordinate is
// both higher and further to the left, ie where they represent the "top right" edge.
// If it's not true then this square will be picked up by another pair. Special case: if the rows are
// equal then it's also good as long as the first point is to the left of the second point
fn find_unaligned_squares_for_row(tree_map: set.Set(TreePos)) {
  let valid_combinations =
    set.to_list(tree_map)
    |> list.sort(compare_pair)
    |> list.combination_pairs
    |> list.filter(fn(pair) {
      let #(#(row1, col1), #(row2, col2)) = pair
      row1 <= row2 && col1 < col2
    })

  // for each combination representing the top corners of a possible square
  // it's only a square if the bottom corners also exist
  list.count(valid_combinations, fn(pair) {
    let #(#(row1, col1), #(row2, col2)) = pair
    let dy = row2 - row1
    let dx = col2 - col1

    set.contains(tree_map, #(row1 + dx, col1 - dy))
    && set.contains(tree_map, #(row1 + dx + dy, col1 + dx - dy))
  })
}

pub fn pt_2(input: #(set.Set(TreePos), List(#(Int, List(Int))))) {
  let #(tree_map, _indexed_trees) = input
  find_unaligned_squares_for_row(tree_map)
}
