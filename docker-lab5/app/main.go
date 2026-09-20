package main

import (
	"encoding/json"
	"log"
	"net/http"
	"os"
)

// Hepsi build sırasında -ldflags -X ile doldurulur.
var (
	version  = "dev"
	commit   = "none"
	buildAt  = "unknown"
	feature  = "baseline" // demo icin: kodun degistigini gormek istedigimiz yer
)

func main() {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	http.HandleFunc("/version", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		json.NewEncoder(w).Encode(map[string]string{
			"version": version, "commit": commit, "buildAt": buildAt, "feature": feature,
		})
	})
	log.Printf("listening on :%s version=%s commit=%s feature=%s", port, version, commit, feature)
	log.Fatal(http.ListenAndServe(":"+port, nil))
}
