buildscript {
    val kotlin_version by extra("1.9.23")
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath("com.android.tools.build:gradle:8.2.2")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlin_version")
        classpath("com.google.gms:google-services:4.4.1") // Alleen deze nodig
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Verwijder deze plugin (conflictgevend):
// plugins {
//     id("com.google.gms.google-services") version "4.4.2" apply false
// }

val newBuildDir = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.set(newBuildDir)

subprojects {
    val newSubprojectBuildDir = newBuildDir.dir(project.name)
    layout.buildDirectory.set(newSubprojectBuildDir)
    evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
