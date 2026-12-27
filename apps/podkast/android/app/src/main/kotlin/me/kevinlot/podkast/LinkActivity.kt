package me.kevinlot.podkast

import android.app.Activity
import android.content.Intent
import android.os.Bundle

// Keeps the link that the user taps, then shows the app. Apart from MainActivity:
// in the task of a messaging app, a second one would take the engine of the first.
class LinkActivity : Activity() {
    companion object {
        private var link: String? = null

        fun takeLink(): String? {
            val taken = link
            link = null
            return taken
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        link = intent.dataString
        startActivity(
            Intent(this, MainActivity::class.java)
                .setAction(Intent.ACTION_MAIN)
                .addCategory(Intent.CATEGORY_LAUNCHER)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
        finish()
    }
}
