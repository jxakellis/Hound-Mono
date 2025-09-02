function formatFirstLastName(abbreviateLastName: boolean, forUserFirstName?: string, forUserLastName?: string): string {
  const firstName = forUserFirstName?.trim();
  const lastName = forUserLastName?.trim();

  if (firstName !== undefined && firstName !== null && firstName !== '' && lastName !== undefined && lastName !== null && lastName !== '') {
    if (abbreviateLastName) {
      return `${firstName} ${lastName.charAt(0)}`;
    }
    return `${firstName} ${lastName}`;
  }

  if (firstName !== undefined && firstName !== null && firstName !== '') {
    return firstName;
  }

  if (lastName !== undefined && lastName !== null && lastName !== '') {
    return lastName;
  }

  return 'No Name';
}

export {
  formatFirstLastName,
};
