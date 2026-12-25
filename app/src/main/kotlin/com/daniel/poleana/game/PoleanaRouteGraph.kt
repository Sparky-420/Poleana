package com.daniel.poleana.game

/** Shared playable branch graph. Coordinates use logical (Y,X), 0-based. */
enum class RouteChoice { STRAIGHT, SAFE }
data class RouteNode(val id: String, val y: Double, val x: Double, val slot: Int)
data class RouteBranch(
    val color: PlayerColor,
    val bifurcationTrackIndex: Int,
    val convergenceTrackIndex: Int,
    val straightTrackIndices: List<Int>,
    val safeCells: List<RouteNode>
)
object PoleanaRouteGraph {
    val branches: Map<PlayerColor, RouteBranch> = listOf(
        RouteBranch(PlayerColor.BLUE,5,10,listOf(6,7,8,9),listOf(
            RouteNode("BLUE_SAFE_1",5.5,1.5,1),RouteNode("BLUE_SAFE_2",6.0,2.5,2),
            RouteNode("BLUE_SAFE_3",7.0,2.5,3),RouteNode("BLUE_SAFE_4",8.0,2.5,4),
            RouteNode("BLUE_SAFE_5",9.0,2.5,5),RouteNode("BLUE_SAFE_6",10.0,2.5,6),
            RouteNode("BLUE_SAFE_7",10.5,1.5,7))),
        RouteBranch(PlayerColor.YELLOW,20,25,listOf(21,22,23,24),listOf(
            RouteNode("YELLOW_SAFE_1",14.5,5.5,1),RouteNode("YELLOW_SAFE_2",13.5,6.0,2),
            RouteNode("YELLOW_SAFE_3",13.5,7.0,3),RouteNode("YELLOW_SAFE_4",13.5,8.0,4),
            RouteNode("YELLOW_SAFE_5",13.5,9.0,5),RouteNode("YELLOW_SAFE_6",13.5,10.0,6),
            RouteNode("YELLOW_SAFE_7",14.5,10.5,7))),
        RouteBranch(PlayerColor.GREEN,35,40,listOf(36,37,38,39),listOf(
            RouteNode("GREEN_SAFE_1",10.5,14.5,1),RouteNode("GREEN_SAFE_2",10.0,13.5,2),
            RouteNode("GREEN_SAFE_3",9.0,13.5,3),RouteNode("GREEN_SAFE_4",8.0,13.5,4),
            RouteNode("GREEN_SAFE_5",7.0,13.5,5),RouteNode("GREEN_SAFE_6",6.0,13.5,6),
            RouteNode("GREEN_SAFE_7",5.5,14.5,7))),
        RouteBranch(PlayerColor.RED,50,55,listOf(51,52,53,54),listOf(
            RouteNode("RED_SAFE_1",1.5,10.5,1),RouteNode("RED_SAFE_2",2.5,9.0,2),
            RouteNode("RED_SAFE_3",2.5,8.0,3),RouteNode("RED_SAFE_4",2.5,7.0,4),
            RouteNode("RED_SAFE_5",2.5,6.0,5),RouteNode("RED_SAFE_6",2.5,5.0,6),
            RouteNode("RED_SAFE_7",1.5,5.5,7)))
    ).associateBy { it.color }
    fun branch(color: PlayerColor): RouteBranch =
        requireNotNull(branches[color]) { "Missing route branch for $color" }
    fun validate(): Boolean = branches.size == 4 && branches.values.all {
        it.safeCells.size == 7 && it.safeCells.map(RouteNode::slot) == (1..7).toList() &&
            it.straightTrackIndices.size == 4 &&
            it.convergenceTrackIndex - it.bifurcationTrackIndex == 5
    }
}
