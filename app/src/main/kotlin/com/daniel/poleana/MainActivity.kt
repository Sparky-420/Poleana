package com.daniel.poleana

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.runtime.Composable
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.rememberNavController
import androidx.navigation.toRoute
import com.daniel.poleana.game.PlayerColor
import com.daniel.poleana.game.PlayerConfig
import com.daniel.poleana.ui.screens.GameScreen
import com.daniel.poleana.ui.screens.HomeScreen
import com.daniel.poleana.ui.screens.LobbyScreen
import com.daniel.poleana.ui.screens.RulesScreen
import com.daniel.poleana.ui.theme.PoleanaTheme
import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json

@Serializable
object HomeRoute

@Serializable
object RulesRoute

@Serializable
data class LobbyRoute(
    val configsJson: String,
    val sound: Boolean = true,
    val haptics: Boolean = true
)

@Serializable
data class GameRoute(
    val configsJson: String,
    val allow3d: Boolean = true,
    val sound: Boolean = true,
    val haptics: Boolean = true
)

@Serializable
private data class PlayerConfigDto(
    val name: String,
    val colorName: String,
    val isCpu: Boolean
)

private fun encodeConfigs(configs: List<PlayerConfig>): String =
    Json.encodeToString(
        configs.map {
            PlayerConfigDto(
                name = it.name,
                colorName = it.color.name,
                isCpu = it.isCpu
            )
        }
    )

private fun decodeConfigs(json: String): List<PlayerConfig> =
    Json.decodeFromString<List<PlayerConfigDto>>(json).map {
        PlayerConfig(
            name = it.name,
            color = PlayerColor.valueOf(it.colorName),
            isCpu = it.isCpu
        )
    }

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.dark(android.graphics.Color.TRANSPARENT),
            navigationBarStyle = SystemBarStyle.dark(android.graphics.Color.TRANSPARENT)
        )
        setContent {
            PoleanaTheme {
                PoleanaNavHost()
            }
        }
    }
}

@Composable
fun PoleanaNavHost(allow3dDefault: Boolean = true) {
    val navController = rememberNavController()
    NavHost(
        navController = navController,
        startDestination = HomeRoute
    ) {
        composable<HomeRoute> {
            HomeScreen(
                onStartGame = { configs, sound, haptics ->
                    navController.navigate(
                        GameRoute(
                            configsJson = encodeConfigs(configs),
                            allow3d = allow3dDefault,
                            sound = sound,
                            haptics = haptics
                        )
                    )
                },
                onOpenLobby = { configs, sound, haptics ->
                    navController.navigate(
                        LobbyRoute(
                            configsJson = encodeConfigs(configs),
                            sound = sound,
                            haptics = haptics
                        )
                    )
                },
                onOpenRules = {
                    navController.navigate(RulesRoute)
                }
            )
        }

        composable<RulesRoute> {
            RulesScreen(
                onBack = { navController.popBackStack() }
            )
        }

        composable<LobbyRoute> { backStackEntry ->
            val route: LobbyRoute = backStackEntry.toRoute()
            val configs = decodeConfigs(route.configsJson)
            LobbyScreen(
                configs = configs,
                onBack = { navController.popBackStack() },
                onStartGame = { finalConfigs ->
                    navController.navigate(
                        GameRoute(
                            configsJson = encodeConfigs(finalConfigs),
                            allow3d = allow3dDefault,
                            sound = route.sound,
                            haptics = route.haptics
                        )
                    ) {
                        popUpTo<LobbyRoute> { inclusive = true }
                    }
                }
            )
        }

        composable<GameRoute> { backStackEntry ->
            val route: GameRoute = backStackEntry.toRoute()
            val configs = decodeConfigs(route.configsJson)
            GameScreen(
                configs = configs,
                allow3d = route.allow3d,
                initialSound = route.sound,
                initialHaptics = route.haptics,
                onOpenRules = { navController.navigate(RulesRoute) },
                onExitHome = {
                    navController.popBackStack<HomeRoute>(inclusive = false)
                }
            )
        }
    }
}
