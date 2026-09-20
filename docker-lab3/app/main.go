package main

import (
	"fmt"
	"log"
	"net/http"
	"os"
)

// ldflags ile build sırasında set edilir: -X main.version=...
var version = "dev"

func main() {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	http.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		fmt.Fprintf(w, "lab3 order-service | version=%s\n", version)
	})
	http.HandleFunc("/healthz", func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusOK)
		fmt.Fprintln(w, "ok")
	})

	log.Printf("listening on :%s (version=%s)", port, version)
	log.Fatal(http.ListenAndServe(":"+port, nil))
}
