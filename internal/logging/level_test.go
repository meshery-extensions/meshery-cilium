package logging

import (
	"testing"

	"github.com/sirupsen/logrus"
)

func TestLevelForDebug(t *testing.T) {
	tests := []struct {
		name  string
		debug bool
		want  logrus.Level
	}{
		{name: "info by default", debug: false, want: logrus.InfoLevel},
		{name: "debug when DEBUG is true", debug: true, want: logrus.DebugLevel},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got := LevelForDebug(tt.debug)
			if got == logrus.PanicLevel {
				t.Fatal("the level is PanicLevel, so the adapter does not log errors")
			}
			if got != tt.want {
				t.Errorf("LevelForDebug(%t) = %s, want %s", tt.debug, got, tt.want)
			}
		})
	}
}
