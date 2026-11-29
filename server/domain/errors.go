package domain

import (
	"errors"
	"fmt"
)

var ErrBusy = errors.New("Wait for Minder to finish.")

// Code names a failure for clients and logs.
type Code string

const (
	CodeBusy          Code = "busy"
	CodeInvalidField  Code = "invalid_field"
	CodeConflict      Code = "conflict"
	CodeNotFound      Code = "not_found"
	CodeLimitReached  Code = "limit_reached"
	CodeModelError    Code = "model_error"
	CodeInternalError Code = "internal_error"
	CodeUnauthorized  Code = "unauthorized"
)

func ErrorCode(e error) Code {
	var invalid *Invalid
	var model *ModelError
	switch {
	case errors.Is(e, ErrBusy):
		return CodeBusy
	case errors.As(e, &invalid):
		return CodeInvalidField
	case errors.Is(e, ErrConflict):
		return CodeConflict
	case errors.Is(e, ErrNotFound):
		return CodeNotFound
	case errors.Is(e, ErrLimit):
		return CodeLimitReached
	case errors.As(e, &model):
		return CodeModelError
	default:
		return CodeInternalError
	}
}

// Describe gives the owner a short message. Model and internal failures show a fixed text, never their details.
func Describe(e error) string {
	switch ErrorCode(e) {
	case CodeModelError, CodeInternalError:
		return "Minder could not finish. Try again."
	}
	return fmt.Sprint(e)
}
