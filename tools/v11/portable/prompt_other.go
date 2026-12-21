//go:build !windows

package main

func confirm(string) bool { return false }
