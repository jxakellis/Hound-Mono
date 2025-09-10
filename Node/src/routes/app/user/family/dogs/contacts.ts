import express from 'express';

import {
  getContacts, createContact, updateContact, deleteContact,
} from '../../../../../controllers/routes/app/user/family/dogs/contacts.js';
import { validateAndAttachContact } from '../../../../../main/tools/validate/validateContact.js';

const contactsRouter = express.Router({ mergeParams: true });

contactsRouter.use(['/'], validateAndAttachContact);

contactsRouter.get(['/'], getContacts);
contactsRouter.patch(['/'], getContacts);

contactsRouter.post(['/'], createContact);
contactsRouter.put(['/'], updateContact);
contactsRouter.delete(['/'], deleteContact);

export { contactsRouter };
