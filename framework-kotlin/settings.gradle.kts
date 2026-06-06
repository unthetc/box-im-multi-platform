pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
        maven { url = uri("https://jitpack.io") }


        maven { url = uri("https://maven.aliyun.com/repository/public") }


    }
}

rootProject.name = "framework-kotlin"

// Core 模块
include(":core:common")
include(":core:network")
include(":core:database")
include(":core:domain")
include(":core:theme")
include(":core:ui")
include(":core:media-picker")
include(":core:service")
include(":core:config")

// Feature 模块
include(":feature:auth")
include(":feature:chat")
include(":feature:friend")
include(":feature:group")
include(":feature:profile")
include(":feature:sticker")
