/*
 * Copyright 2024 The Android Open Source Project
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     https://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */
import java.util.Properties

plugins {
    alias(libs.plugins.android.application)
}

// Ugyanaz a kulcs, mint a telefonos és az órás Tintáé (folio/android/key.properties).
val keyProps = Properties().apply {
    val f = rootProject.file("../folio/android/key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}
// A verzió a telefonos Tintáéval egyezik (folio/pubspec.yaml).
val pubspec = rootProject.file("../folio/pubspec.yaml").readText()
val ver = Regex("""(?m)^version: ([0-9.]+)\+([0-9]+)""").find(pubspec)!!.groupValues

android {
    enableKotlin = false
    namespace = "hu.pacuka.tinta.watchface"
    compileSdk = 36

    defaultConfig {
        applicationId = "hu.pacuka.tinta.watchface"
        minSdk = 33
        targetSdk = 33
        versionCode = ver[2].toInt()
        versionName = ver[1]
    }

    signingConfigs {
        create("release") {
            if (keyProps.containsKey("storeFile")) {
                storeFile = rootProject.file("../folio/android/app/" + keyProps["storeFile"]).takeIf { it.exists() }
                    ?: file(keyProps["storeFile"] as String)
                storePassword = keyProps["storePassword"] as String
                keyAlias = keyProps["keyAlias"] as String
                keyPassword = keyProps["keyPassword"] as String
            }
        }
    }

    buildTypes {
        debug {
          isMinifyEnabled = true
        }
        release {
            isMinifyEnabled = true
            // Ensure shrink resources is false, to avoid potential for them
            // being removed.
            isShrinkResources = false

            signingConfig = signingConfigs.getByName(if (keyProps.containsKey("storeFile")) "release" else "debug")
        }
    }
}
