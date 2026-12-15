package yio.tro.opacha.desktop;

import com.badlogic.gdx.backends.lwjgl3.Lwjgl3Application;
import com.badlogic.gdx.backends.lwjgl3.Lwjgl3ApplicationConfiguration;
import yio.tro.opacha.PlatformType;
import yio.tro.opacha.YioGdxGame;

public final class DesktopLauncher {
    private DesktopLauncher() { }

    public static void main(String[] args) {
        Lwjgl3ApplicationConfiguration config = new Lwjgl3ApplicationConfiguration();
        config.setTitle("Opacha Galaxy");
        config.setWindowedMode(480, 800);
        config.setResizable(true);
        config.useVsync(true);
        YioGdxGame.platformType = PlatformType.pc;
        new Lwjgl3Application(new YioGdxGame(), config);
    }
}
