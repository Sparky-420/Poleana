package com.daniel.poleana

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import com.daniel.poleana.ui.theme.PoleanaTheme
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class PoleanaUiRobolectricTest {

    @get:Rule
    val composeTestRule = createComposeRule()

    @Test
    fun `inicio a partida local 2D y tirar los dados`() {
        composeTestRule.setContent {
            PoleanaTheme {
                PoleanaNavHost(allow3dDefault = false)
            }
        }
        composeTestRule.waitForIdle()

        composeTestRule.onNodeWithText("Poleana").assertIsDisplayed()
        composeTestRule.onNodeWithTag("mode_local_button").performScrollTo().performClick()
        composeTestRule.waitForIdle()

        composeTestRule.onNodeWithTag("start_game_button").performScrollTo().performClick()
        composeTestRule.waitForIdle()

        composeTestRule.onNodeWithTag("turn_banner").assertIsDisplayed()
        composeTestRule.onNodeWithText("Sin tirar").assertIsDisplayed()

        composeTestRule.onNodeWithTag("roll_dice_button").performClick()
        composeTestRule.mainClock.advanceTimeBy(3000L)
        composeTestRule.waitForIdle()

        composeTestRule.onNodeWithTag("history_button").performClick()
        composeTestRule.waitForIdle()

        composeTestRule.onNodeWithTag("history_sheet").assertIsDisplayed()
    }
}
