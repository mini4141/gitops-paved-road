package main

import (
	"io"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestHelloHappyPath(t *testing.T) {
	srv := httptest.NewServer(newMux(slog.New(slog.NewJSONHandler(io.Discard, nil)), "test"))
	defer srv.Close()
	resp, err := http.Get(srv.URL + "/hello")
	if err != nil || resp.StatusCode != 200 {
		t.Fatalf("hello failed: %v %v", err, resp)
	}
	body, _ := io.ReadAll(resp.Body)
	if !strings.Contains(string(body), `"version":"test"`) {
		t.Fatalf("unexpected body %s", body)
	}
}
