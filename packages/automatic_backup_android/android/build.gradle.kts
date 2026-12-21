plugins {
    id("com.android.library")
}

if (findProperty("android.builtInKotlin") == "false") {
    apply(plugin = "kotlin-android")
}

android {
    namespace = "io.github.amanfucci.shelftally.automatic_backup"
    compileSdk = 36

    defaultConfig {
        minSdk = 24
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}
