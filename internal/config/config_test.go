package config

import "testing"

func TestBlogURLFromEnv(t *testing.T) {
	t.Setenv("CADENZA_ENV", "")
	t.Setenv("CADENZA_BLOG_URL", "http://127.0.0.1:8081")
	t.Setenv("CADENZA_BLOG_URL_PROD", "https://crossroads.net.cn")
	local := "http://127.0.0.1:8081/agent-blog/server/api/cadenza/music"
	prod := "https://crossroads.net.cn/agent-blog/server/api/cadenza/music"
	if blogURLFromEnv() != local {
		t.Fatalf("local: got %s", blogURLFromEnv())
	}
	t.Setenv("CADENZA_ENV", "production")
	if blogURLFromEnv() != prod {
		t.Fatalf("production: got %s", blogURLFromEnv())
	}
	t.Setenv("CADENZA_BLOG_URL_PROD", "")
	if blogURLFromEnv() != prod {
		t.Fatalf("production default: got %s", blogURLFromEnv())
	}
}

func TestNormalizeBlogURL(t *testing.T) {
	got := normalizeBlogURL("https://example.com")
	want := "https://example.com/agent-blog/server/api/cadenza/music"
	if got != want {
		t.Fatalf("origin: got %s", got)
	}
	full := "https://example.com/agent-blog/server/api/cadenza/music"
	if normalizeBlogURL(full+"/") != full {
		t.Fatal("full url should stay")
	}
	if normalizeBlogURL("  ") != "" {
		t.Fatal("blank")
	}
}

func TestNormalizeDomain(t *testing.T) {
	if normalizeDomain("cdn.example.com/") != "https://cdn.example.com" {
		t.Fatal("scheme")
	}
	if normalizeDomain("https://cdn.example.com") != "https://cdn.example.com" {
		t.Fatal("keep")
	}
}
